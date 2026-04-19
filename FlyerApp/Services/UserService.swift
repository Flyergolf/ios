import Foundation

final class UserService {
    static let shared = UserService()
    private let client = APIClient.shared

    private init() {}

    // MARK: - Get User Profile (includes customFields with addresses)

    func getUserProfile(userId: String) async throws -> UserProfileResponse {
        try await client.get(path: "users/\(userId)")
    }

    // MARK: - Update Address

    func updateAddress(userId: String, type: AddressType, address: Address) async throws -> UpdateAddressResponse {
        let body = UpdateAddressBody(customFields: [type.rawValue: address])
        return try await client.put(path: "users/\(userId)", body: body)
    }
}

// MARK: - Request / Response Models

struct UpdateAddressBody: Encodable {
    let customFields: [String: Address]
}

struct UpdateAddressResponse: Codable {
    let success: Bool
    let message: String?
}

struct UserProfileResponse: Codable {
    let userId: String?
    let email: String?
    let customFields: UserCustomFields?

    struct UserCustomFields: Codable {
        let shippingAddress: Address?
        let billingAddress: Address?

        // Allow unknown keys without failing
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            shippingAddress = try container.decodeIfPresent(Address.self, forKey: .shippingAddress)
            billingAddress = try container.decodeIfPresent(Address.self, forKey: .billingAddress)
        }

        private enum CodingKeys: String, CodingKey {
            case shippingAddress, billingAddress
        }
    }

    func address(for type: AddressType) -> Address? {
        switch type {
        case .shipping: return customFields?.shippingAddress
        case .billing: return customFields?.billingAddress
        }
    }
}
