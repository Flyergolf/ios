import Foundation

@MainActor
class AuthViewModel: ObservableObject {
    @Published var user: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var isInitializing = true
    @Published var error: String?
    @Published var needsPasswordSetup = false
    @Published var passwordSetupEmail: String?

    private var sessionExpiredObserver: Any?

    init() {
        sessionExpiredObserver = NotificationCenter.default.addObserver(
            forName: .sessionExpired, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                // Only handle if currently authenticated — prevents race where
                // a failed restoreSession() posts sessionExpired after a fresh login
                guard self?.isAuthenticated == true else { return }
                self?.user = nil
                self?.isAuthenticated = false
            }
        }
    }

    deinit {
        if let observer = sessionExpiredObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func login(email: String, password: String) async {
        isLoading = true
        error = nil
        needsPasswordSetup = false

        do {
            let response = try await AuthService.shared.login(email: email, password: password)
            if let user = response.user {
                self.user = user
                self.isAuthenticated = true
            } else {
                self.error = response.message ?? "Login failed"
            }
        } catch let apiError as APIError {
            if case .passwordNotSet(let email) = apiError {
                self.passwordSetupEmail = email
                self.needsPasswordSetup = true
            } else {
                self.error = apiError.errorDescription
            }
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func setPassword(password: String, confirmPassword: String) async {
        guard let email = passwordSetupEmail else { return }
        isLoading = true
        error = nil

        do {
            let response = try await AuthService.shared.setPassword(
                email: email,
                password: password,
                confirmPassword: confirmPassword
            )
            if let user = response.user {
                self.user = user
                self.isAuthenticated = true
                self.needsPasswordSetup = false
                self.passwordSetupEmail = nil
            } else {
                self.error = response.message ?? "Failed to set password"
            }
        } catch let apiError as APIError {
            self.error = apiError.errorDescription
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func logout() async {
        await AuthService.shared.logout()
        user = nil
        isAuthenticated = false
    }

    func initializeSession() async {
        if let session = await AuthService.shared.restoreSession() {
            user = session.user
            isAuthenticated = true
        }
        isInitializing = false
    }
}
