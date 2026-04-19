import Foundation

// MARK: - Shipping Rates

struct ShippingRate: Codable, Identifiable {
    let methodId: Int
    let carrier: String
    let carrierName: String
    let name: String
    let price: Double
    let currency: String
    let description: String?

    var id: Int { methodId }

    var formattedPrice: String {
        CurrencyFormatting.format(amount: price, currency: currency)
    }
}

struct ShippingRatesResponse: Codable {
    let success: Bool
    let rates: [ShippingRate]
}

// MARK: - Create Transaction

struct CreateTransactionRequest: Encodable {
    let type: String
    let listing: CreateTransactionListing
    let customer: CreateTransactionParty
    let provider: CreateTransactionParty
    let initialTransition: String
    let metadata: [String: String]?
}

struct CreateTransactionListing: Encodable {
    let id: String
    let title: String
    let images: [[String: String]]?
    let price: CreateTransactionPrice
}

struct CreateTransactionPrice: Encodable {
    let amount: Double
    let currency: String
}

struct CreateTransactionParty: Encodable {
    let id: String
    let displayName: String?
    let email: String?
}

struct CreateTransactionResponse: Codable {
    let transactionId: String
    let status: String?
}

// MARK: - Transaction Transition

struct TransitionRequest: Encodable {
    let transition: String
    let performedBy: String
    let metadata: [String: String]?
}

struct TransitionResponse: Codable {
    let message: String?
    let transactionId: String
    let transition: String?
    let fromState: String?
    let toState: String?
    let status: String?
}

// MARK: - Payment Intent

struct CreatePaymentIntentRequest: Encodable {
    let transactionId: String
    let amount: Int
    let currency: String
}

struct CreatePaymentIntentResponse: Codable {
    let success: Bool
    let paymentIntentId: String
    let clientSecret: String
    let status: String?
    let amount: Int?
    let currency: String?
    let customerId: String?
}

// MARK: - Confirm Payment

struct ConfirmPaymentRequest: Encodable {
    let transactionId: String
    let paymentIntentId: String
}

struct ConfirmPaymentResponse: Codable {
    let success: Bool
    let paymentIntentId: String?
    let status: String?
    let chargeId: String?
    let receiptUrl: String?
}
