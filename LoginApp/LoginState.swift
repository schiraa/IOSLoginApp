
import Foundation

enum LoginState: Equatable {
    case idle
    case validating
    case loggingIn
    case success
    case error(message: String)
    case lockedOut(remaining: TimeInterval)
}
