import Foundation
import StripePaymentSheet

@MainActor
class PaymentMethodsViewModel: ObservableObject {
    private let service = PaymentMethodsService.shared

    @Published var paymentMethods: [PaymentMethod] = []
    @Published var isLoading = false
    @Published var isProcessing = false
    @Published var error: String?
    @Published var successMessage: String?

    // Stripe PaymentSheet for adding a new card
    @Published var paymentSheet: PaymentSheet?

    // Confirmation alert for delete
    @Published var methodToDelete: PaymentMethod?
    @Published var showDeleteConfirmation = false

    // MARK: - Load Payment Methods

    func loadPaymentMethods() async {
        isLoading = true
        error = nil

        do {
            let response = try await service.getPaymentMethods()
            paymentMethods = response.paymentMethods
        } catch {
            self.error = "Load error: \(error)"
        }

        isLoading = false
    }

    // MARK: - Prepare Add Card (SetupIntent flow)

    func prepareAddCard() async {
        isProcessing = true
        error = nil

        do {
            let response = try await service.createSetupIntent()

            var config = PaymentSheet.Configuration()
            config.merchantDisplayName = "Flyer"
            config.customer = .init(
                id: response.customerId,
                ephemeralKeySecret: response.ephemeralKey
            )
            config.allowsDelayedPaymentMethods = false

            paymentSheet = PaymentSheet(
                setupIntentClientSecret: response.setupIntentClientSecret,
                configuration: config
            )
        } catch {
            self.error = "Failed to prepare card setup"
        }

        isProcessing = false
    }

    // MARK: - Handle Add Card Result

    func onAddCardComplete(result: PaymentSheetResult) async {
        switch result {
        case .completed:
            successMessage = "Card added successfully"
            paymentSheet = nil
            await loadPaymentMethods()
        case .canceled:
            paymentSheet = nil
        case .failed(let error):
            self.error = "Failed to add card: \(error.localizedDescription)"
            paymentSheet = nil
        }
    }

    // MARK: - Delete Payment Method

    func confirmDelete(_ method: PaymentMethod) {
        methodToDelete = method
        showDeleteConfirmation = true
    }

    func deletePaymentMethod() async {
        guard let method = methodToDelete else { return }

        isProcessing = true
        error = nil
        successMessage = nil

        do {
            _ = try await service.deletePaymentMethod(id: method.id)
            paymentMethods.removeAll { $0.id == method.id }
            successMessage = "Card removed"
        } catch {
            self.error = "Failed to remove card"
        }

        methodToDelete = nil
        isProcessing = false
    }

    // MARK: - Set Default

    func setDefault(_ method: PaymentMethod) async {
        guard !method.isDefault else { return }

        isProcessing = true
        error = nil
        successMessage = nil

        do {
            _ = try await service.setDefaultPaymentMethod(id: method.id)
            await loadPaymentMethods()
            successMessage = "Default card updated"
        } catch {
            self.error = "Failed to set default card"
        }

        isProcessing = false
    }
}
