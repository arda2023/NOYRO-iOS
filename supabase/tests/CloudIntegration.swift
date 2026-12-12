// Build instead of the production SupabaseProject.swift. Local disposable stack only.
import Foundation

nonisolated enum SupabaseProject {
    static let url = URL(string: "http://127.0.0.1:59241")
    static let publishableKey = ProcessInfo.processInfo.environment["NOYRO_LOCAL_KEY"]!
}

@MainActor private final class MemoryStore: CloudSessionStore {
    var saved: CloudSession?
    func load() throws -> CloudSession? { saved }
    func save(_ session: CloudSession) throws { saved = session }
    func clear() { saved = nil }

    func expireAccessToken() {
        let session = saved!
        saved = CloudSession(id: session.id, accessToken: session.accessToken,
                             refreshToken: session.refreshToken, expiresAt: .distantPast)
    }
}

private final class CloudStub: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    struct Reply: @unchecked Sendable { let stub: CloudStub }
    @MainActor static var pending: CheckedContinuation<Reply, Never>?

    override func startLoading() {
        switch request.url!.path {
        case "/auth/v1/signup": respond(["id": UUID().uuidString])
        case "/auth/v1/logout": respond([:])
        case "/rest/v1/rpc/noyro_sync":
            let reply = Reply(stub: self)
            Task { @MainActor in
                Self.pending!.resume(returning: reply)
                Self.pending = nil
            }
        default: preconditionFailure("Unexpected stub request")
        }
    }

    func respond(_ body: [String: Any]) {
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: body))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main private struct CloudIntegration {
    @MainActor static func main() async {
        do {
            try await run()
            print("Cloud integration passed")
        } catch CloudError.server(let status, let code) {
            print("HTTP", status, code ?? "unknown")
            exit(1)
        } catch let error as CloudError {
            print("Cloud test failed:", error)
            exit(1)
        } catch {
            print("Test failed:", type(of: error))
            exit(1)
        }
    }

    // Use the isolated local Postgres container as the trusted entitlement issuer.
    static func grantPremium(to id: UUID) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["docker", "exec", ProcessInfo.processInfo.environment["NOYRO_LOCAL_DB"]!,
                             "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1", "-c",
                             "insert into public.noyro_premium(account_id) values ('\(id)')"]
        try process.run()
        process.waitUntilExit()
        precondition(process.terminationStatus == 0)
    }

    @MainActor static func run() async throws {
        let password = UUID().uuidString
        let first = "\(UUID())@example.invalid"
        let second = "\(UUID())@example.invalid"
        let store = MemoryStore()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [CloudStub.self]
        let waiting = CloudService(http: URLSession(configuration: config), store: store)
        try await waiting.signUp(email: first, password: password)
        precondition(waiting.userID == nil && store.saved == nil)

        let interruptedID = UUID()
        store.saved = CloudSession(id: interruptedID, accessToken: UUID().uuidString,
                                   refreshToken: UUID().uuidString, expiresAt: .distantFuture)
        let restoring = Task { try await waiting.restore() }
        let delayed = await withCheckedContinuation { CloudStub.pending = $0 }
        do {
            _ = try await waiting.sync([])
            preconditionFailure("Unexpected overlap")
        } catch CloudError.busy {}
        await waiting.signOut()
        delayed.stub.respond(["id": interruptedID.uuidString, "premium": true])
        do {
            try await restoring.value
            preconditionFailure("Restored after logout")
        } catch is CancellationError {}
        precondition(waiting.userID == nil && !waiting.isPremium && store.saved == nil)

        let http = CloudAPI.makeSession()
        let cloud = CloudService(http: http, store: store)
        try await cloud.restore()
        try await cloud.signUp(email: first, password: password)
        let id = cloud.userID
        precondition(id != nil && cloud.email?.lowercased() == first.lowercased() && !cloud.isPremium)
        try grantPremium(to: id!)
        let original = NoyroItem(title: "Grüße\u{0}🌿", steps: [StepItem(title: "Schritt")])
        var tombstone = original
        tombstone.deletedAt = original.updatedAt.addingTimeInterval(0.001)
        let merged = try await cloud.sync([original, tombstone])
        precondition(merged == [tombstone] && cloud.isPremium)
        let repeated = try await cloud.sync([original])
        precondition(repeated == [tombstone])

        let previousToken = store.saved!.refreshToken
        store.expireAccessToken()
        let restored = CloudService(http: http, store: store)
        try await restored.restore()
        precondition(restored.userID == id && store.saved?.refreshToken != previousToken)
        let revoked = MemoryStore()
        revoked.saved = store.saved
        precondition(restored.isPremium)
        await restored.signOut()
        let stale = CloudService(http: http, store: revoked)
        do {
            try await stale.restore()
            preconditionFailure("Session survived logout")
        } catch CloudError.signedOut {}
        precondition(revoked.saved == nil)
        precondition(restored.userID == nil && store.saved == nil && !restored.isPremium)
        try await restored.signUp(email: second, password: password)
        precondition(restored.userID != id && !restored.isPremium)
        let empty = try await restored.sync([])
        precondition(empty.isEmpty)
        // Regression: the two versions differ by one ULP but have the same
        // 15-significant-digit JSONB projection. The newer live edit must win.
        var older = original
        older.updatedAt = Date(timeIntervalSinceReferenceDate: 818780338.659789)
        older.deletedAt = older.updatedAt
        var newer = original
        newer.updatedAt = Date(timeIntervalSinceReferenceDate: 818780338.6597891)
        let secondSnapshot = try await restored.sync([newer, older])
        precondition(secondSnapshot == [newer])
        let many = (1...1005).map { NoyroItem(title: String($0)) }
        let all = try await restored.sync(many)
        precondition(all.count == many.count + 1)
        precondition(Set(all.map(\.id)) == Set((many + [original]).map(\.id)))
        var catalog = Plan()
        var label = CustomCategory(name: "Reisen", rgb: 0xDE6892)
        precondition(catalog.updateCategory(label))
        var thought = NoyroItem(title: "Fahrkarte", customCategoryID: label.id)
        catalog.save(thought)
        _ = try await restored.sync(catalog.syncRows)
        var other = Plan()
        other.merge(remote: try await restored.sync([]))
        precondition(other.categoryName(other.item(thought.id)?.categoryID) == "Reisen")
        precondition(other.visible.count == many.count + 2)
        label.name = "Urlaub"
        precondition(other.updateCategory(label))
        catalog.merge(remote: try await restored.sync(other.syncRows))
        precondition(catalog.categories.first?.name == "Urlaub")
        precondition(catalog.updateCategory(label, remove: true))
        thought.title = "Fahrkarte buchen"
        other.save(thought)
        other.merge(remote: try await restored.sync(catalog.syncRows))
        precondition(other.categories.isEmpty && other.item(thought.id)?.categoryID == nil)
        precondition(other.item(thought.id)?.title == thought.title)
        try await restored.deleteAccount()
        precondition(restored.userID == nil && store.saved == nil)
        try await restored.signIn(email: first, password: password)
        let pulled = try await restored.sync([])
        precondition(pulled == [tombstone])
        try await restored.deleteAccount()
        do {
            _ = try await restored.sync([original])
            preconditionFailure("Signed-out write accepted")
        } catch CloudError.signedOut {}
    }
}
