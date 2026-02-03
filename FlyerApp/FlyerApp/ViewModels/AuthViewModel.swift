import Foundation

@MainActor
class AuthViewModel: ObservableObject {
    @Published var user: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var isInitializing = true
    @Published var error: String?

    func login(email: String, password: String) async {
        isLoading = true
        error = nil

        do {
            let response = try await AuthService.shared.login(email: email, password: password)
            if let user = response.user {
                self.user = user
                self.isAuthenticated = true
            } else {
                self.error = response.message ?? "Login failed"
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
