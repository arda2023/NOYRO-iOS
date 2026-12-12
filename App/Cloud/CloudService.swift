import Foundation
import Observation

@MainActor @Observable final class CloudService {
    private(set) var userID: UUID?
    private(set) var email: String?
    private(set) var isPremium = false

    @ObservationIgnored private var current: CloudSession?
    @ObservationIgnored private var operation: UUID?
    private let api: CloudAPI
    private let store: any CloudSessionStore

    convenience init() {
        self.init(http: CloudAPI.makeSession(), store: CloudKeychain())
    }

    init(http: URLSession, store: any CloudSessionStore) {
        api = CloudAPI(http: http)
        self.store = store
    }

    func restore() async throws {
        try await exclusively { ticket in
            guard let saved = try store.load() else {
                reset()
                return
            }
            _ = try await snapshot(saved, items: nil, ticket: ticket)
        }
    }

    func signIn(email: String, password: String) async throws {
        try await authenticate(.password(email: email, password: password, register: false))
    }

    func signUp(email: String, password: String) async throws {
        try await authenticate(.password(email: email, password: password, register: true))
    }

    func signOut() async {
        operation = nil
        let previous = current ?? (try? store.load())
        clear()
        if let previous { await api.logout(previous) }
    }

    func deleteAccount() async throws {
        try await exclusively { ticket in
            guard let current else { throw CloudError.signedOut }
            try await authorized(current, ticket: ticket) { session in
                try await api.delete(session)
            }
            try check(ticket)
            clear()
        }
    }

    func sync(_ items: [NoyroItem]) async throws -> [NoyroItem] {
        try await exclusively { ticket in
            guard let current else { throw CloudError.signedOut }
            return try await snapshot(current, items: items, ticket: ticket)
        }
    }

    // Reject overlapping work instead of queueing a task list behind a possible
    // account switch. Logout invalidates the ticket even while waiting for I/O.
    private func exclusively<T>(_ body: (UUID) async throws -> T) async throws -> T {
        try Task.checkCancellation()
        guard operation == nil else { throw CloudError.busy }
        let ticket = UUID()
        operation = ticket
        defer { if operation == ticket { operation = nil } }
        return try await body(ticket)
    }

    private func check(_ ticket: UUID) throws {
        guard operation == ticket else { throw CancellationError() }
    }

    func authenticate(_ identity: CloudIdentity) async throws {
        try await exclusively { ticket in
            let candidate = try await api.authenticate(identity)
            let previous = current ?? (try? store.load())
            if let candidate {
                do {
                    try check(ticket)
                    let (account, _) = try await api.snapshot(candidate, items: nil)
                    try check(ticket)
                    try store.save(candidate)
                    apply(candidate, account)
                } catch {
                    await api.logout(candidate)
                    throw error
                }
            } else {
                try check(ticket)
                // Supabase returned a user but no session. Confirmation is pending.
                clear()
            }
            if let previous, previous.accessToken != candidate?.accessToken {
                await api.logout(previous)
                try check(ticket)
            }
        }
    }

    private func snapshot(_ session: CloudSession, items: [NoyroItem]?, ticket: UUID) async throws -> [NoyroItem] {
        try await authorized(session, ticket: ticket) { valid in
            let (account, merged) = try await api.snapshot(valid, items: items)
            try check(ticket)
            apply(valid, account)
            return merged
        }
    }

    private func authorized<T>(_ initial: CloudSession, ticket: UUID,
                               perform: (CloudSession) async throws -> T) async throws -> T {
        var session = initial
        var refreshed = false
        if session.expiresAt.timeIntervalSinceNow < 60 {
            session = try await refresh(session, ticket: ticket)
            refreshed = true
        }
        while true {
            try check(ticket)
            do {
                let result = try await perform(session)
                try check(ticket)
                return result
            } catch CloudError.server(status: 401, code: _) {
                try check(ticket)
                guard !refreshed else {
                    clear()
                    throw CloudError.signedOut
                }
                session = try await refresh(session, ticket: ticket)
                refreshed = true
            }
        }
    }

    private func refresh(_ session: CloudSession, ticket: UUID) async throws -> CloudSession {
        do {
            let renewed = try await api.refresh(session)
            try check(ticket)
            // Persist rotation before any further network request.
            try store.save(renewed)
            if current?.id == renewed.id { current = renewed }
            return renewed
        } catch CloudError.server(let status, let code) {
            try check(ticket)
            if status == 401 || ["refresh_token_not_found", "refresh_token_already_used",
                                 "session_not_found", "session_expired", "user_not_found",
                                 "user_banned", "invalid_grant"].contains(code) {
                clear()
                throw CloudError.signedOut
            }
            throw CloudError.server(status: status, code: code)
        }
    }

    private func apply(_ session: CloudSession, _ account: CloudAccount) {
        current = session
        userID = account.id
        email = account.email
        isPremium = account.premium
    }

    private func clear() {
        store.clear()
        reset()
    }

    private func reset() {
        current = nil
        userID = nil
        email = nil
        isPremium = false
    }
}
