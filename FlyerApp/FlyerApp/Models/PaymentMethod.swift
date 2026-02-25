import Foundation

struct PaymentMethod: Codable, Identifiable {
    let id: String
    let type: String
    let card: PaymentMethodCard?
    let billingDetails: PaymentMethodBillingDetails?
    let isDefault: Bool
}

struct PaymentMethodCard: Codable {
    let brand: String
    let last4: String
    let expMonth: Int
    let expYear: Int
}

struct PaymentMethodBillingDetails: Codable {
    let name: String?
    let email: String?
}

// MARK: - API Responses

struct PaymentMethodsResponse: Codable {
    let paymentMethods: [PaymentMethod]
    let defaultPaymentMethodId: String?
}

struct SetupIntentResponse: Codable {
    let success: Bool
    let setupIntentClientSecret: String
    let ephemeralKey: String
    let customerId: String
}

struct SimpleSuccessResponse: Codable {
    let success: Bool
    let message: String?
}
