import Foundation
import Security

@MainActor
protocol CloudSessionStore {
    func load() throws -> CloudSession?
    func save(_ session: CloudSession) throws
    func clear()
}

@MainActor
struct CloudKeychain: CloudSessionStore {
    private let service: String

    init(service: String = "noyro.cloud." + (SupabaseProject.url?.host() ?? "unconfigured")) {
        self.service = service
    }

    private var signedOutKey: String { service + ".signedOut" }
    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "session",
         kSecAttrSynchronizable as String: false,
         kSecUseDataProtectionKeychain as String: true]
    }

    func load() throws -> CloudSession? {
        guard !UserDefaults.standard.bool(forKey: signedOutKey) else { return nil }
        var search = query
        search[kSecReturnData as String] = true
        search[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(search as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw CloudError.keychain(status) }
        guard let data = result as? Data else { throw CloudError.invalidResponse }
        return try JSONDecoder().decode(CloudSession.self, from: data)
    }

    func save(_ session: CloudSession) throws {
        let values: [String: Any] = [
            kSecValueData as String: try JSONEncoder().encode(session),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        var status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            let item = query.merging(values) { _, value in value }
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw CloudError.keychain(status) }
        UserDefaults.standard.removeObject(forKey: signedOutKey)
    }

    func clear() {
        // signOut cannot throw. Prevent restoration even if protected data is locked.
        UserDefaults.standard.set(true, forKey: signedOutKey)
        SecItemDelete(query as CFDictionary)
    }
}
