import Foundation

class CheckoutService {
    static let shared = CheckoutService()
    private let client = APIClient.shared

    // MARK: - Shipping Rates

    func getShippingRates(
        fromPostalCode: String,
        toPostalCode: String,
        weight: Double,
        fromCountry: String = "GB",
        toCountry: String = "GB"
    ) async throws -> [ShippingRate] {
        let params: [String: String] = [
            "from_postal_code": fromPostalCode,
            "to_postal_code": toPostalCode,
            "from_country": fromCountry,
            "to_country": toCountry,
            "weight": String(weight),
            "weight_unit": "kilogram"
        ]
        let response: ShippingRatesResponse = try await client.get(path: "shipping/rates", params: params)
        return response.rates
    }

    // MARK: - Create Transaction

    func createTransaction(
        listing: Listing,
        customer: User,
        providerId: String,
        providerName: String?
    ) async throws -> CreateTransactionResponse {
        let imageUrls: [[String: String]]? = listing.images?.compactMap { img in
            if img.data.hasPrefix("http") {
                return ["url": img.data]
            }
            return nil
        }

        let body = CreateTransactionRequest(
            type: "purchase",
            listing: CreateTransactionListing(
                id: listing.listingId,
                title: listing.title,
                images: imageUrls,
                price: CreateTransactionPrice(
                    amount: listing.price / 100,
                    currency: listing.currency
                )
            ),
            customer: CreateTransactionParty(
                id: customer.id,
                displayName: customer.displayName,
                email: customer.email
            ),
            provider: CreateTransactionParty(
                id: providerId,
                displayName: providerName,
                email: nil
            ),
            initialTransition: "INQUIRE",
            metadata: nil
        )
        return try await client.post(path: "transactions", body: body)
    }

    // MARK: - Transition Transaction

    func transitionTransaction(
        transactionId: String,
        transition: String,
        performedBy: String,
        metadata: [String: String]? = nil
    ) async throws -> TransitionResponse {
        let body = TransitionRequest(
            transition: transition,
            performedBy: performedBy,
            metadata: metadata
        )
        return try await client.post(path: "transactions/\(transactionId)/transition", body: body)
    }

    // MARK: - Payment Intent

    func createPaymentIntent(
        transactionId: String,
        amount: Int,
        currency: String
    ) async throws -> CreatePaymentIntentResponse {
        let body = CreatePaymentIntentRequest(
            transactionId: transactionId,
            amount: amount,
            currency: currency
        )
        return try await client.post(path: "payments/create-intent", body: body)
    }

    // MARK: - Confirm Payment

    func confirmPayment(
        transactionId: String,
        paymentIntentId: String
    ) async throws -> ConfirmPaymentResponse {
        let body = ConfirmPaymentRequest(
            transactionId: transactionId,
            paymentIntentId: paymentIntentId
        )
        return try await client.post(path: "payments/confirm", body: body)
    }
}
