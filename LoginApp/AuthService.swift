import Foundation
import Security


protocol AuthServicing {
    mutating func login(username: String, password: String) async throws -> Bool
    func saveRememberedCredentials(username: String, password: String) throws
    func loadRememberedCredentials() throws -> (username: String, password: String)?
    func clearRememberedCredentials() throws
}

enum AuthError: Error, LocalizedError, Equatable {
    case invalidCredentials
    case lockedOut
    case offline
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidCredentials: return "Invalid username or password."
        case .lockedOut: return "Too many attempts. Try again later."
        case .offline: return "You're offline. Please check your connection."
        case .unknown: return "Something went wrong. Please try again."
        }
    }
}

extension AuthServicing {
    func saveRememberedCredentials(username: String, password: String) throws {}
    func loadRememberedCredentials() throws -> (username: String, password: String)? { nil }
    func clearRememberedCredentials() throws {}
}

struct MockAuthService: AuthServicing {
    var shouldSucceed: Bool = true
    private var failedAttempts: Int = 0
    private var lockUntil: Date? = nil
    private let credentialsStore: CredentialsStoring = KeychainCredentialsStore()

    mutating func login(username: String, password: String) async throws -> Bool {
        try await Task.sleep(nanoseconds: 300_000_000) // 0.3s simulate network

        if let until = lockUntil, Date() < until {
            throw AuthError.lockedOut
        }

        let validUsername = "test.user@example.com"
        let validPassword = "password"

        // Check credentials
        let isValid = (username == validUsername && password == validPassword)

        if isValid {
            // Reset failure state on success
            failedAttempts = 0
            lockUntil = nil
            return true
        } else {
            // Increment failures and possibly lock out
            failedAttempts += 1
            if failedAttempts >= 3 {
                failedAttempts = 0
                lockUntil = Date().addingTimeInterval(10)
                throw AuthError.lockedOut
            } else {
                throw AuthError.invalidCredentials
            }
        }
    }

    func saveRememberedCredentials(username: String, password: String) throws {
        try credentialsStore.save(Credentials(username: username, password: password))
    }

    func loadRememberedCredentials() throws -> (username: String, password: String)? {
        if let creds = try credentialsStore.load() {
            return (creds.username, creds.password)
        }
        return nil
    }

    func clearRememberedCredentials() throws {
        try credentialsStore.clear()
    }
}

