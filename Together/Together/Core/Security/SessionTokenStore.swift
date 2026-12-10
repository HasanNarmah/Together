import Foundation
import Security
import Synchronization

/// Persists the session token issued by the authentication backend.
protocol SessionTokenStore: Sendable {
    func token() -> String?
    func save(_ token: String) throws
    func clear() throws
}

enum KeychainError: Error {
    case unhandledStatus(OSStatus)
}

struct KeychainTokenStore: SessionTokenStore {
    var service = "com.together.session"
    var account = "current-user"

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    func token() -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    func save(_ token: String) throws {
        try clear()
        var query = baseQuery
        query[kSecValueData as String] = Data(token.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError.unhandledStatus(status) }
    }

    func clear() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unhandledStatus(status)
        }
    }
}

/// Used by previews and tests so they never touch the real keychain.
final class InMemoryTokenStore: SessionTokenStore {
    private let storage = Mutex<String?>(nil)

    func token() -> String? {
        storage.withLock { $0 }
    }

    func save(_ token: String) throws {
        storage.withLock { $0 = token }
    }

    func clear() throws {
        storage.withLock { $0 = nil }
    }
}
