import Foundation

nonisolated enum CloudError: Error, Equatable {
    case signedOut
    case busy
    case invalidResponse
    case keychain(OSStatus)
    case server(status: Int, code: String?)
}

nonisolated enum CloudIdentity: Sendable {
    enum Provider: String, Sendable { case apple, google }
    case password(email: String, password: String, register: Bool, challenge: String? = nil)
    case signupCallback(code: String, verifier: String)
    case identity(Provider, token: String, nonce: String, appleUser: String? = nil)
    case confirmation(email: String, code: String)
}

nonisolated struct CloudSession: Codable, Sendable {
    let id: UUID
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date
    // Only the identifier returned by AuthenticationServices, never an Apple token.
    var appleUser: String? = nil
}

nonisolated struct CloudAccount: Decodable, Sendable {
    let id: UUID
    let email: String?
    let premium: Bool
    let items: [CloudRecord]?
}

/// The server compares metadata only. Keep the Codable payload lossless, including
/// fields that Postgres JSONB cannot represent (e.g. embedded U+0000 in text).
nonisolated struct CloudRecord: Codable, Sendable {
    let id: UUID
    let modified: Double
    let deleted: Bool
    let payload: Data

    private static func version(_ item: NoyroItem) -> Double {
        max(item.updatedAt, item.deletedAt ?? item.updatedAt).timeIntervalSinceReferenceDate
    }

    init(_ item: NoyroItem, encoder: JSONEncoder) throws {
        id = item.id
        modified = Self.version(item)
        deleted = item.deletedAt != nil
        payload = try encoder.encode(item)
    }

    func item(decoder: JSONDecoder) throws -> NoyroItem {
        let item = try decoder.decode(NoyroItem.self, from: payload)
        // PostgreSQL compares float8 at full precision, but jsonb_build_object
        // rounds the echoed number to 15 significant digits. Keep the payload's
        // exact Date, including sub-microsecond differences, for the next upload.
        let exact = Self.version(item)
        let rounding = abs(exact) * 5e-15 + exact.ulp
        guard item.id == id, item.isValid, (item.deletedAt != nil) == deleted,
              exact.isFinite, abs(exact - modified) <= rounding else {
            throw CloudError.invalidResponse
        }
        return item
    }
}

nonisolated final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

nonisolated struct CloudAPI: Sendable {
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 90
        return URLSession(configuration: configuration)
    }

    let http: URLSession

    private struct AuthResponse: Decodable {
        struct User: Decodable { let id: UUID }
        let id: UUID?
        let user: User?
        let access_token: String?
        let refresh_token: String?
        let expires_at: Double?
        let expires_in: Double?

        func session() throws -> CloudSession {
            guard let user, let access_token, !access_token.isEmpty,
                  let refresh_token, !refresh_token.isEmpty,
                  let expiry = expires_at ?? expires_in.map({ Date().timeIntervalSince1970 + $0 })
            else { throw CloudError.invalidResponse }
            return CloudSession(id: user.id, accessToken: access_token, refreshToken: refresh_token,
                                expiresAt: Date(timeIntervalSince1970: expiry))
        }
    }

    private struct Failure: Decodable {
        let error_code: String?
        let code: String?
        let error: String?
        enum CodingKeys: CodingKey { case error_code, code, error }
        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            // Auth also returns an integer "code", whereas PostgREST uses a string.
            error_code = try? values.decode(String.self, forKey: .error_code)
            code = try? values.decode(String.self, forKey: .code)
            error = try? values.decode(String.self, forKey: .error)
        }
    }

    private func post(_ path: String, _ body: some Encodable, token: String? = nil) async throws -> Data {
        guard let url = URL(string: path, relativeTo: SupabaseProject.url)?.absoluteURL, url.host != nil else {
            throw CloudError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(SupabaseProject.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token {
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await http.data(for: request, delegate: NoRedirects())
        guard let httpResponse = response as? HTTPURLResponse else { throw CloudError.invalidResponse }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let failure = try? JSONDecoder().decode(Failure.self, from: data)
            throw CloudError.server(status: httpResponse.statusCode,
                                    code: failure?.error_code ?? failure?.code ?? failure?.error)
        }
        return data
    }

    func authenticate(_ identity: CloudIdentity) async throws -> CloudSession? {
        let data: Data
        switch identity {
        case let .password(email, password, register, challenge):
            return try await authenticate(email: email, password: password, registering: register, challenge: challenge)
        case let .signupCallback(code, verifier):
            data = try await post("auth/v1/token?grant_type=pkce", ["auth_code": code, "code_verifier": verifier])
        case let .identity(provider, token, nonce, _):
            guard !token.isEmpty, !nonce.isEmpty else { throw CloudError.invalidResponse }
            data = try await post("auth/v1/token?grant_type=id_token",
                                  ["provider": provider.rawValue, "id_token": token, "nonce": nonce])
        case let .confirmation(email, code):
            data = try await post("auth/v1/verify", ["type": "signup", "email": email, "token": code])
        }
        var session = try JSONDecoder().decode(AuthResponse.self, from: data).session()
        if case let .identity(.apple, _, _, appleUser) = identity { session.appleUser = appleUser }
        return session
    }

    func authenticate(email: String, password: String, registering: Bool, challenge: String?) async throws -> CloudSession? {
        let path = registering ? "auth/v1/signup" : "auth/v1/token?grant_type=password"
        var fields = ["email": email, "password": password]
        if registering, let challenge {
            fields["code_challenge"] = challenge
            fields["code_challenge_method"] = "s256"
        }
        let data = try await post(path, fields)
        let response = try JSONDecoder().decode(AuthResponse.self, from: data)
        if registering, response.access_token == nil, response.refresh_token == nil,
           response.id != nil || response.user != nil {
            return nil
        }
        return try response.session()
    }

    func refresh(_ session: CloudSession) async throws -> CloudSession {
        let data = try await post("auth/v1/token?grant_type=refresh_token", ["refresh_token": session.refreshToken])
        var renewed = try JSONDecoder().decode(AuthResponse.self, from: data).session()
        guard renewed.id == session.id else { throw CloudError.invalidResponse }
        renewed.appleUser = session.appleUser
        return renewed
    }

    func logout(_ session: CloudSession) async {
        _ = try? await post("auth/v1/logout?scope=local", [:] as [String: String], token: session.accessToken)
    }

    func delete(_ session: CloudSession) async throws {
        _ = try await post("rest/v1/rpc/noyro_delete_account", ["p_account": session.id], token: session.accessToken)
    }

    @concurrent
    func snapshot(_ session: CloudSession, items: [NoyroItem]?) async throws -> (CloudAccount, [NoyroItem]) {
        struct Input: Encodable {
            let p_account: UUID
            let p_items: [CloudRecord]?
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let records = try items?.map { try CloudRecord($0, encoder: encoder) }
        let data = try await post("rest/v1/rpc/noyro_sync", Input(p_account: session.id, p_items: records),
                                  token: session.accessToken)
        let decoder = JSONDecoder()
        let account = try decoder.decode(CloudAccount.self, from: data)
        guard account.id == session.id, (items == nil) == (account.items == nil) else {
            throw CloudError.invalidResponse
        }
        return (account, try account.items?.map { try $0.item(decoder: decoder) } ?? [])
    }
}
