import Foundation
import SwiftUI
import StripePaymentSheet

enum CheckoutStep: Int, CaseIterable {
    case shipping = 0
    case shippingMethod = 1
    case review = 2
    case payment = 3
    case confirmation = 4

    var title: String {
        switch self {
        case .shipping: return "Shipping Address"
        case .shippingMethod: return "Shipping Method"
        case .review: return "Review Order"
        case .payment: return "Payment"
        case .confirmation: return "Confirmation"
        }
    }
}

@MainActor
class CheckoutViewModel: ObservableObject {
    let listing: Listing
    private let checkoutService = CheckoutService.shared
    private let messagesService = MessagesService.shared
    private let userService = UserService.shared

    // Step tracking
    @Published var currentStep: CheckoutStep = .shipping

    // Shipping address
    @Published var line1 = ""
    @Published var line2 = ""
    @Published var city = ""
    @Published var state = ""
    @Published var postalCode = ""
    @Published var country = "GB"

    // Shipping rates
    @Published var shippingRates: [ShippingRate] = []
    @Published var selectedRate: ShippingRate?
    @Published var isLoadingRates = false

    // Payment
    @Published var paymentSheet: PaymentSheet?
    @Published var paymentSheetReady = false

    // State
    @Published var isProcessing = false
    @Published var error: String?
    @Published var purchaseComplete = false
    @Published var createdTransactionId: String?

    // Internal tracking
    private var transactionId: String?
    private var paymentIntentId: String?

    // Computed
    var shippingAddress: Address {
        Address(line1: line1, line2: line2, city: city, state: state, postalCode: postalCode, country: country)
    }

    var isAddressValid: Bool { shippingAddress.isValid }

    var itemPrice: Double { listing.price / 100 }
    var shippingPrice: Double { selectedRate?.price ?? 0 }
    var totalPrice: Double { itemPrice + shippingPrice }

    var formattedItemPrice: String { CurrencyFormatting.format(amount: itemPrice, currency: listing.currency) }
    var formattedShippingPrice: String { CurrencyFormatting.format(amount: shippingPrice, currency: listing.currency) }
    var formattedTotalPrice: String { CurrencyFormatting.format(amount: totalPrice, currency: listing.currency) }

    var canProceedToPayment: Bool { isAddressValid && selectedRate != nil }

    init(listing: Listing) {
        self.listing = listing
    }

    // MARK: - Load Saved Address

    func loadSavedAddress() async {
        do {
            let user = try await AuthService.shared.getMe()
            guard let fields = user.customFields,
                  let fieldValue = fields[AddressType.shipping.rawValue],
                  let dict = fieldValue.dictValue else { return }

            line1 = dict["line1"] as? String ?? ""
            line2 = dict["line2"] as? String ?? ""
            city = dict["city"] as? String ?? ""
            state = dict["state"] as? String ?? ""
            postalCode = dict["postalCode"] as? String ?? ""
            country = dict["country"] as? String ?? ""
        } catch {
            // Silently fail — user can enter address manually
        }
    }

    // MARK: - Shipping Rates

    func loadShippingRates(sellerPostalCode: String?) async {
        guard !postalCode.isEmpty else { return }

        isLoadingRates = true
        error = nil

        do {
            let fromPostal = sellerPostalCode ?? postalCode
            shippingRates = try await checkoutService.getShippingRates(
                fromPostalCode: fromPostal,
                toPostalCode: postalCode,
                weight: AppConfig.defaultShippingWeight
            )
        } catch {
            self.error = "Failed to load shipping rates: \(error.localizedDescription)"
        }

        isLoadingRates = false
    }

    // MARK: - Step Navigation

    func proceedToShippingMethod() {
        currentStep = .shippingMethod
    }

    func proceedToReview() {
        currentStep = .review
    }

    func goBack() {
        switch currentStep {
        case .shipping: break
        case .shippingMethod: currentStep = .shipping
        case .review: currentStep = .shippingMethod
        case .payment: currentStep = .review
        case .confirmation: break
        }
    }

    // MARK: - Prepare Payment

    func preparePaymentSheet(customer: User) async {
        isProcessing = true
        error = nil

        do {
            // 1. Create transaction
            let createResponse = try await checkoutService.createTransaction(
                listing: listing,
                customer: customer,
                providerId: listing.sellerId ?? "",
                providerName: listing.author
            )
            transactionId = createResponse.transactionId

            // 2. Transition INQUIRE → INQUIRY is done via initialTransition
            //    Now transition INQUIRY → PENDING_PAYMENT
            _ = try await checkoutService.transitionTransaction(
                transactionId: createResponse.transactionId,
                transition: "INQUIRY_REQUEST_PAYMENT",
                performedBy: customer.id
            )

            // 3. Create payment intent
            let totalCents = Int(round(totalPrice * 100))
            let piResponse = try await checkoutService.createPaymentIntent(
                transactionId: createResponse.transactionId,
                amount: totalCents,
                currency: listing.currency
            )
            paymentIntentId = piResponse.paymentIntentId

            // 4. Configure PaymentSheet
            var config = PaymentSheet.Configuration()
            config.merchantDisplayName = "Flyer"
            config.allowsDelayedPaymentMethods = false

            if let customerId = piResponse.customerId {
                config.customer = .init(id: customerId, ephemeralKeySecret: "")
            }

            paymentSheet = PaymentSheet(
                paymentIntentClientSecret: piResponse.clientSecret,
                configuration: config
            )
            paymentSheetReady = true

        } catch {
            self.error = "Failed to prepare payment: \(error.localizedDescription)"
        }

        isProcessing = false
    }

    // MARK: - Handle Payment Result

    func onPaymentComplete(result: PaymentSheetResult, customer: User) async {
        switch result {
        case .completed:
            isProcessing = true
            error = nil

            do {
                guard let txnId = transactionId, let piId = paymentIntentId else {
                    throw APIError.unknown("Missing transaction or payment data")
                }

                // 5. Confirm payment on backend
                _ = try await checkoutService.confirmPayment(
                    transactionId: txnId,
                    paymentIntentId: piId
                )

                // 6. Transition to PURCHASED
                _ = try await checkoutService.transitionTransaction(
                    transactionId: txnId,
                    transition: "CONFIRM_PAYMENT",
                    performedBy: customer.id
                )

                // 7. Send system message
                let displayName = customer.displayName
                _ = try? await messagesService.sendMessage(
                    transactionId: txnId,
                    content: "System: Purchased by \(displayName)"
                )

                createdTransactionId = txnId
                purchaseComplete = true
                currentStep = .confirmation

                // Save shipping address to user profile for future use
                try? await userService.updateAddress(
                    userId: customer.id,
                    type: .shipping,
                    address: shippingAddress
                )

            } catch {
                self.error = "Payment confirmed but failed to complete order: \(error.localizedDescription)"
            }

            isProcessing = false

        case .canceled:
            // User dismissed PaymentSheet — no action needed
            break

        case .failed(let paymentError):
            self.error = "Payment failed: \(paymentError.localizedDescription)"
        }
    }
}
