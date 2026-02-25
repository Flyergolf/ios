import Foundation

struct User: Codable, Identifiable {
    let id: String
    let email: String
    var firstName: String?
    var lastName: String?
    var marketplaceId: String?
    var customFields: [String: AnyCodable]?

    var displayName: String {
        let parts = [firstName, lastName].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? email : parts.joined(separator: " ")
    }

    enum CodingKeys: String, CodingKey {
        case id, email, firstName, lastName, marketplaceId, customFields
        case _id
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let id = try? container.decode(String.self, forKey: .id) {
            self.id = id
        } else {
            self.id = try container.decode(String.self, forKey: ._id)
        }
        self.email = try container.decode(String.self, forKey: .email)
        self.firstName = try container.decodeIfPresent(String.self, forKey: .firstName)
        self.lastName = try container.decodeIfPresent(String.self, forKey: .lastName)
        self.marketplaceId = try container.decodeIfPresent(String.self, forKey: .marketplaceId)
        self.customFields = try container.decodeIfPresent([String: AnyCodable].self, forKey: .customFields)
    }

    init(id: String, email: String, firstName: String? = nil, lastName: String? = nil, marketplaceId: String? = nil, customFields: [String: AnyCodable]? = nil) {
        self.id = id
        self.email = email
        self.firstName = firstName
        self.lastName = lastName
        self.marketplaceId = marketplaceId
        self.customFields = customFields
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(email, forKey: .email)
        try container.encodeIfPresent(firstName, forKey: .firstName)
        try container.encodeIfPresent(lastName, forKey: .lastName)
        try container.encodeIfPresent(marketplaceId, forKey: .marketplaceId)
        try container.encodeIfPresent(customFields, forKey: .customFields)
    }
}
