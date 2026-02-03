import Foundation

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var showLogoutConfirmation = false

    func confirmLogout() {
        showLogoutConfirmation = true
    }
}
