import Foundation

class ListingsService {
    static let shared = ListingsService()
    private let client = APIClient.shared

    func searchListings(
        query: String? = nil,
        status: String = "published",
        sortBy: String = "createdAt",
        sortOrder: String = "desc",
        page: Int = 1,
        limit: Int = 20,
        minPrice: Double? = nil,
        maxPrice: Double? = nil,
        category1: String? = nil
    ) async throws -> ListingsSearchData {
        var params: [String: String] = [
            "status": status,
            "sortBy": sortBy,
            "sortOrder": sortOrder,
            "page": String(page),
            "limit": String(limit)
        ]
        if let query = query, !query.isEmpty {
            params["q"] = query
        }
        if let minPrice = minPrice {
            params["minPrice"] = String(minPrice)
        }
        if let maxPrice = maxPrice {
            params["maxPrice"] = String(maxPrice)
        }
        if let category1 = category1 {
            params["category1"] = category1
        }

        let response: ListingsSearchResponse = try await client.get(path: "listings/search", params: params)
        return response.data
    }

    func getListings(
        status: String = "published",
        sellerId: String? = nil
    ) async throws -> [Listing] {
        var params: [String: String] = ["status": status]
        if let sellerId = sellerId {
            params["sellerId"] = sellerId
        }

        let response: ListingsResponse = try await client.get(path: "listings", params: params)
        return response.listings
    }

    func getMyListings(status: String? = nil) async throws -> [Listing] {
        var params: [String: String] = [:]
        if let status = status {
            params["status"] = status
        }

        let response: MyListingsResponse = try await client.get(path: "listings/my-listings", params: params)
        return response.listings ?? []
    }

    func createListing(body: CreateListingBody) async throws -> CreateListingResponse {
        try await client.post(path: "listings", body: body)
    }

    func getCategories(parentId: String? = nil, level: Int? = nil) async throws -> [Category] {
        var params: [String: String] = [:]
        if let parentId = parentId {
            params["parentId"] = parentId
        }
        if let level = level {
            params["level"] = String(level)
        }

        let response: CategoriesResponse = try await client.get(path: "categories", params: params)
        return response.categories
    }

    func getListingFields() async throws -> [ListingField] {
        let response: ListingFieldsResponse = try await client.get(path: "listing-fields", params: ["activeOnly": "true"])
        return response.fields
    }
}

struct MyListingsResponse: Codable {
    var success: Bool?
    var listings: [Listing]?
    var pagination: Pagination?
}

struct Pagination: Codable {
    var total: Int?
    var page: Int?
    var pages: Int?
    var limit: Int?
}

struct CreateListingBody: Encodable {
    let title: String
    let description: String
    let price: Double
    let currency: String
    var categoryIds: CategoryIds?
    var customFields: [String: String]?
    var tags: [String]?
    var status: String?
    var images: [ImageUpload]?
}

struct ImageUpload: Encodable {
    let data: String
    let contentType: String
    let filename: String
    let size: Int
}

struct CreateListingResponse: Codable {
    let success: Bool
    var message: String?
    var listing: Listing?
}
