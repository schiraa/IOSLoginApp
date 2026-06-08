
import Foundation
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    
    @Published var username: String = ""
    @Published var password: String = ""
    @Published var rememberMe: Bool = false
    @Published private(set) var state: LoginState = .idle
    @Published private(set) var isLoginEnabled: Bool = false
    @Published private(set) var failureCount: Int = 0
    private var authService: AuthServicing
    private let network: NetworkMonitor
    private var cancellables = Set<AnyCancellable>()
    private let maxFailures = 3
    private var lockoutUntil: Date?


    @MainActor
    init(authService: AuthServicing = MockAuthService(), network: NetworkMonitor = .shared) {
        self.authService = authService
        self.network = network
        bind()
        loadRemembered()
    }

    private func bind() {
        Publishers.CombineLatest($username, $password)
            .map { !$0.0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !$0.1.isEmpty }
            .receive(on: RunLoop.main)
            .assign(to: &$isLoginEnabled)

        // When fields change, reset error state if any
        Publishers.Merge($username.dropFirst().map { _ in () }, $password.dropFirst().map { _ in () })
            .sink { [weak self] in
                guard let self else { return }
                if case .error = self.state { self.state = .idle }
            }
            .store(in: &cancellables)
    }

    func login() async {
        guard network.isOnline else {
            state = .error(message: AuthError.offline.localizedDescription)
            return
        }
        if let until = lockoutUntil, until > Date() {
            let remaining = until.timeIntervalSinceNow
            state = .lockedOut(remaining: remaining)
            return
        }

        state = .loggingIn
        do {
            let ok = try await authService.login(username: username, password: password)
            if ok {
                failureCount = 0
                state = .success
                persistRememberMe()
            } else {
                // Shouldn't happen with current mock
                incrementFailure(with: AuthError.unknown)
            }
        } catch let error as AuthError {
            incrementFailure(with: error)
        } catch {
            incrementFailure(with: .unknown)
        }
    }

    private func incrementFailure(with error: AuthError) {
        failureCount += 1
        if failureCount >= maxFailures {
            lockoutUntil = Date().addingTimeInterval(20)
            state = .lockedOut(remaining: 20)
        } else {
            state = .error(message: error.localizedDescription)
        }
    }

    // Remember me persistence (UserDefaults for simplicity)
    private let rememberKey = "remember_me"
    private let rememberedUserKey = "remembered_username"

    private func persistRememberMe() {
        UserDefaults.standard.set(rememberMe, forKey: rememberKey)
            
            if rememberMe {
                // SECURE: Username is now encrypted in the Keychain
                KeychainHelper.save(value: username, forKey: rememberedUserKey)
            } else {
                // SECURE: Clear the username from the Keychain
                KeychainHelper.delete(forKey: rememberedUserKey)
            }
    }

    private func loadRemembered() {
        let isRemembered = UserDefaults.standard.bool(forKey: rememberKey)

        if isRemembered {
            // Fetch the secured username string from the Keychain
            self.username = KeychainHelper.read(forKey: rememberedUserKey) ?? ""
            self.rememberMe = true
        }
    }
}

