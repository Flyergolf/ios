import Foundation

struct Transaction: Codable, Identifiable {
    let transactionId: String
    let marketplaceId: String
    let type: String
    let currentState: String
    let listing: TransactionListing
    let customer: TransactionParty
    let provider: TransactionParty
    var paymentDetails: PaymentDetails?
    var shippingDetails: ShippingDetails?
    var messageCount: Int?
    var lastMessageAt: String?
    let createdAt: String
    let updatedAt: String

    var id: String { transactionId }

    var isSale: Bool { type == "sale" }
    var isPurchase: Bool { type == "purchase" }
}

struct TransactionListing: Codable {
    let id: String
    var title: String?
    var images: [ListingImage]?
    var price: Price?

    var firstImageURL: URL? {
        guard let urlString = images?.first?.url else { return nil }
        return URL(string: urlString)
    }
}

struct ListingImage: Codable {
    let url: String
}

struct Price: Codable {
    let amount: Double
    let currency: String

    var formatted: String {
        CurrencyFormatting.format(amount: amount / 100, currency: currency)
    }
}

struct TransactionParty: Codable {
    let id: String
    var displayName: String?
    var email: String?
    var avatar: String?

    var name: String {
        displayName ?? email ?? "Unknown"
    }
}

struct PaymentDetails: Codable {
    var amount: Double?
    var currency: String?
    var status: String?
    var paidAt: String?
}

struct ShippingDetails: Codable {
    var trackingNumber: String?
    var carrier: String?
    var estimatedDelivery: String?
}

struct TransactionsResponse: Codable {
    let transactions: [Transaction]
    var total: Int?
    var page: Int?
    var limit: Int?
}

enum TransactionState: String, CaseIterable {
    case initial = "INITIAL"
    case inquiry = "INQUIRY"
    case customerMadeOffer = "CUSTOMER_MADE_OFFER"
    case providerMadeOffer = "PROVIDER_MADE_OFFER"
    case pendingPayment = "PENDING_PAYMENT"
    case pendingConfirmation = "PENDING_CONFIRMATION"
    case paymentExpired = "PAYMENT_EXPIRED"
    case purchased = "PURCHASED"
    case shippingAdded = "SHIPPING_ADDED"
    case delivered = "DELIVERED"
    case received = "RECEIVED"
    case completed = "COMPLETED"
    case reviewedByCustomer = "REVIEWED_BY_CUSTOMER"
    case reviewedByProvider = "REVIEWED_BY_PROVIDER"
    case reviewed = "REVIEWED"
    case canceled = "CANCELED"
    case declined = "DECLINED"
    case disputed = "DISPUTED"

    var displayName: String {
        switch self {
        case .initial: return "Initial"
        case .inquiry: return "Inquiry"
        case .customerMadeOffer: return "Offer Sent"
        case .providerMadeOffer: return "Offer Received"
        case .pendingPayment: return "Pending Payment"
        case .pendingConfirmation: return "Pending Confirmation"
        case .paymentExpired: return "Payment Expired"
        case .purchased: return "Purchased"
        case .shippingAdded: return "Shipping Added"
        case .delivered: return "Delivered"
        case .received: return "Received"
        case .completed: return "Completed"
        case .reviewedByCustomer: return "Reviewed"
        case .reviewedByProvider: return "Reviewed"
        case .reviewed: return "Reviewed"
        case .canceled: return "Canceled"
        case .declined: return "Declined"
        case .disputed: return "Disputed"
        }
    }

    var isActive: Bool {
        switch self {
        case .initial, .inquiry, .customerMadeOffer, .providerMadeOffer,
             .pendingPayment, .pendingConfirmation, .purchased, .shippingAdded, .delivered:
            return true
        default:
            return false
        }
    }

    var isFinal: Bool {
        switch self {
        case .completed, .reviewed, .reviewedByCustomer, .reviewedByProvider, .canceled, .declined:
            return true
        default:
            return false
        }
    }
}
