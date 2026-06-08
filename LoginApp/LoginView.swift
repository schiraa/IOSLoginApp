
import SwiftUI

struct LoginView: View {
    @StateObject private var vm = LoginViewModel()

    var body: some View {
        VStack(spacing: 16) {
            Text("Login").font(.largeTitle).bold().accessibilityIdentifier("loginTitle")

            TextField("Username", text: $vm.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("username")

            SecureField("Password", text: $vm.password)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("password")

            Toggle("Remember me", isOn: $vm.rememberMe)
                .accessibilityIdentifier("rememberMe")

            if case .error(let message) = vm.state {
                Text(message)
                    .foregroundStyle(.red)
                    .accessibilityIdentifier("errorLabel")
            } else if case .lockedOut(let remaining) = vm.state {
                Text("Locked out. Try again in \(Int(remaining))s")
                    .foregroundStyle(.orange)
                    .accessibilityIdentifier("lockoutLabel")
            }

            Button {
                Task { await vm.login() }
            } label: {
                if vm.state == .loggingIn {
                    ProgressView()
                } else {
                    Text("Login")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!vm.isLoginEnabled || vm.state == .loggingIn)
            .accessibilityIdentifier("loginButton")

            if vm.failureCount > 0 && vm.failureCount < 3 {
                Text("Attempts: \(vm.failureCount)/3")
                    .font(.footnote)
                    .accessibilityIdentifier("attemptsLabel")
            }

            NavigationLink("Continue", destination: Text("Welcome, \(vm.username)!")
                .font(.title)
                .accessibilityIdentifier("welcomeMessage"), isActive: Binding(get: { vm.state == .success }, set: { _ in }))
                .accessibilityIdentifier("continueLink")
                .hidden()
        }
        .padding()
    }
}

#Preview {
    NavigationStack { LoginView() }
}
