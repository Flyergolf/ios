import Foundation

final class PaymentMethodsService {
    static let shared = PaymentMethodsService()
    private let client = APIClient.shared

    private init() {}

    func getPaymentMethods() async throws -> PaymentMethodsResponse {
        try await client.get(path: "payments/methods")
    }

    func createSetupIntent() async throws -> SetupIntentResponse {
        try await client.post(path: "payments/setup-intent")
    }

    func deletePaymentMethod(id: String) async throws -> SimpleSuccessResponse {
        try await client.delete(path: "payments/methods/\(id)")
    }

    func setDefaultPaymentMethod(id: String) async throws -> SimpleSuccessResponse {
        try await client.put(path: "payments/methods/\(id)/default")
    }
}
