import Foundation

struct Listing: Codable, Identifiable {
    let listingId: String
    let marketplaceId: String
    let title: String
    let description: String
    let price: Double
    let currency: String
    var images: [ListingImageData]?
    var author: String?
    var sellerId: String?
    var status: String?
    var categoryIds: CategoryIds?
    var customFields: [String: AnyCodable]?
    var tags: [String]?
    var createdAt: String?
    var updatedAt: String?
    var searchScore: Double?

    var id: String { listingId }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        listingId = try c.decode(String.self, forKey: .listingId)
        marketplaceId = try c.decode(String.self, forKey: .marketplaceId)
        let rawTitle = try c.decode(String.self, forKey: .title)
title = rawTitle.replacing(/\s+/, with: " ").trimmingCharacters(in: .whitespaces)
        description = try c.decode(String.self, forKey: .description)
        price = try c.decode(Double.self, forKey: .price)
        currency = try c.decode(String.self, forKey: .currency)
        images = try c.decodeIfPresent([ListingImageData].self, forKey: .images)
        author = try c.decodeIfPresent(String.self, forKey: .author)
        sellerId = try c.decodeIfPresent(String.self, forKey: .sellerId)
        status = try c.decodeIfPresent(String.self, forKey: .status)
        categoryIds = try c.decodeIfPresent(CategoryIds.self, forKey: .categoryIds)
        customFields = try c.decodeIfPresent([String: AnyCodable].self, forKey: .customFields)
        tags = try c.decodeIfPresent([String].self, forKey: .tags)
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
        updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        searchScore = try c.decodeIfPresent(Double.self, forKey: .searchScore)
    }

    var firstImageURL: URL? {
        guard let first = images?.first else { return nil }
        // Images may be base64 data URIs or regular URLs
        if first.data.hasPrefix("http") {
            return URL(string: first.data)
        }
        // For base64 images, construct a data URI
        if !first.data.hasPrefix("data:") {
            return URL(string: "data:\(first.contentType ?? "image/jpeg");base64,\(first.data)")
        }
        return URL(string: first.data)
    }

    /// Price stored in minor units (pence/cents) from the API
    var formattedPrice: String {
        CurrencyFormatting.format(amount: price / 100, currency: currency)
    }
}

struct ListingImageData: Codable {
    let data: String
    var contentType: String?
    var filename: String?
    var size: Int?
}

struct CategoryIds: Codable {
    var level1: String?
    var level2: String?
    var level3: String?
}

struct ListingsSearchResponse: Codable {
    let success: Bool
    let data: ListingsSearchData
}

struct ListingsSearchData: Codable {
    let listings: [Listing]
    let total: Int
    let page: Int
    let pages: Int
}

struct ListingsResponse: Codable {
    let success: Bool
    let listings: [Listing]
    var count: Int?
}

// Generic wrapper for mixed-type custom fields
struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = NSNull()
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            value = ""
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case is NSNull:
            try container.encodeNil()
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            break
        }
    }

    // Convenience accessors
    var stringValue: String? { value as? String }
    var intValue: Int? { value as? Int }
    var doubleValue: Double? { value as? Double }
    var boolValue: Bool? { value as? Bool }
    var arrayValue: [Any]? { value as? [Any] }
    var dictValue: [String: Any]? { value as? [String: Any] }
}
