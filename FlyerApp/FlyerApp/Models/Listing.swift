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
        if let string = try? container.decode(String.self) {
            value = string
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let array = try? container.decode([String].self) {
            value = array
        } else {
            value = ""
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let string = value as? String {
            try container.encode(string)
        } else if let int = value as? Int {
            try container.encode(int)
        } else if let double = value as? Double {
            try container.encode(double)
        } else if let bool = value as? Bool {
            try container.encode(bool)
        } else if let array = value as? [String] {
            try container.encode(array)
        }
    }
}
