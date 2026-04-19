import SwiftUI

@MainActor
class NavigationCoordinator: ObservableObject {
    @Published var selectedTab: Int = 0
    @Published var pendingTransactionId: String?

    func navigateToInbox(transactionId: String? = nil) {
        pendingTransactionId = transactionId
        selectedTab = 3 // Inbox tab index
    }
}
