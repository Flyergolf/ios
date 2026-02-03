import Foundation

class MarketplaceService {
    static let shared = MarketplaceService()
    private let client = APIClient.shared

    func getOptions() async throws -> [MarketplaceOption] {
        let response: MarketplaceOptionsResponse = try await client.get(path: "marketplace/options", params: ["isPublic": "true"])
        return response.options
    }
}
