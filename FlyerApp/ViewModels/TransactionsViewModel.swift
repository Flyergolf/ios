import Foundation
import SwiftUI

enum TransactionFilter: String, CaseIterable {
    case all = "All"
    case purchases = "Purchases"
    case sales = "Sales"
}

@MainActor
class TransactionsViewModel: ObservableObject {
    @Published var transactions: [Transaction] = []
    @Published var conversations: [Conversation] = []
    @Published var isLoading = false
    @Published var isRefreshing = false
    @Published var filter: TransactionFilter = .all
    @Published var error: String?

    func loadAll(userId: String) async {
        isLoading = true
        error = nil

        // Load conversations and transactions in parallel
        async let conversationsTask = loadConversations()
        async let transactionsTask = loadTransactions(userId: userId)

        await conversationsTask
        await transactionsTask

        isLoading = false
        isRefreshing = false
    }

    private func loadConversations() async {
        do {
            conversations = try await MessagesService.shared.getConversations()
        } catch {
            // Conversations may fail if no messages yet, that's ok
            conversations = []
        }
    }

    private func loadTransactions(userId: String) async {
        do {
            transactions = try await TransactionsService.shared.getTransactions(userId: userId, type: nil)
        } catch {
            self.error = error.localizedDescription
        }
    }

    func refresh(userId: String) async {
        isRefreshing = true
        await loadAll(userId: userId)
    }

    func otherPartyName(for transaction: Transaction, currentUserId: String) -> String {
        if transaction.customer.id == currentUserId {
            return transaction.provider.name
        } else {
            return transaction.customer.name
        }
    }

    func roleLabel(for transaction: Transaction, currentUserId: String) -> String {
        if transaction.customer.id == currentUserId {
            return "From"
        } else {
            return "To"
        }
    }

    static func stateColor(_ state: String) -> Color {
        guard let txState = TransactionState(rawValue: state) else {
            return Color(hex: "#666666")
        }
        switch txState {
        case .completed, .reviewed:
            return Color(hex: "#34C759")
        case .purchased, .delivered:
            return Color(hex: "#007AFF")
        case .pendingPayment, .pendingConfirmation:
            return Color(hex: "#FF9500")
        case .canceled, .declined:
            return Color(hex: "#FF3B30")
        case .disputed:
            return Color(hex: "#FF3B30")
        case .initial, .inquiry:
            return Color(hex: "#666666")
        case .customerMadeOffer, .providerMadeOffer:
            return Color(hex: "#FF9500")
        case .paymentExpired:
            return Color(hex: "#FF3B30")
        case .shippingAdded:
            return Color(hex: "#007AFF")
        case .received:
            return Color(hex: "#34C759")
        case .reviewedByCustomer, .reviewedByProvider:
            return Color(hex: "#34C759")
        }
    }

    static func stateDisplayName(_ state: String) -> String {
        TransactionState(rawValue: state)?.displayName ?? state
    }
}
