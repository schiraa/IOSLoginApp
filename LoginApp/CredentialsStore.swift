import Foundation
import Security

struct Credentials: Equatable {
    let username: String
    let password: String
}

protocol CredentialsStoring {
    func save(_ credentials: Credentials) throws
    func load() throws -> Credentials?
    func clear() throws
}

enum CredentialsStoreError: Error {
    case unexpectedStatus(OSStatus)
}

final class KeychainCredentialsStore: CredentialsStoring {
    private let service = "LoginApp.Credentials"
    private let account = "default"

    func save(_ credentials: Credentials) throws {
        // Serialize as username\npassword
        let combined = credentials.username + "\n" + credentials.password
        let data = Data(combined.utf8)

        // Delete any existing item first
        try clear()

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw CredentialsStoreError.unexpectedStatus(status) }
    }

    func load() throws -> Credentials? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else {
            throw CredentialsStoreError.unexpectedStatus(status)
        }
        guard let combined = String(data: data, encoding: .utf8) else { return nil }
        let parts = combined.split(separator: "\n", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        return Credentials(username: parts[0], password: parts[1])
    }

    func clear() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        if status == errSecItemNotFound { return }
        guard status == errSecSuccess else { throw CredentialsStoreError.unexpectedStatus(status) }
    }
}
