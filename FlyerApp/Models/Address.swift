import Foundation

enum AddressType: String, Codable {
    case shipping = "shippingAddress"
    case billing = "billingAddress"

    var displayTitle: String {
        switch self {
        case .shipping: return "Shipping Address"
        case .billing: return "Billing Address"
        }
    }
}

struct Address: Codable, Equatable {
    var line1: String
    var line2: String
    var city: String
    var state: String
    var postalCode: String
    var country: String

    static let empty = Address(line1: "", line2: "", city: "", state: "", postalCode: "", country: "")

    var isValid: Bool {
        !line1.trimmingCharacters(in: .whitespaces).isEmpty &&
        !city.trimmingCharacters(in: .whitespaces).isEmpty &&
        !postalCode.trimmingCharacters(in: .whitespaces).isEmpty &&
        !country.trimmingCharacters(in: .whitespaces).isEmpty
    }
}
