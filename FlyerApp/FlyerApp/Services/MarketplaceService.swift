import Foundation

class MarketplaceService {
    static let shared = MarketplaceService()
    private let client = APIClient.shared

    func getOptions() async throws -> [MarketplaceOption] {
        let response: MarketplaceOptionsResponse = try await client.get(path: "marketplace/options", params: ["isPublic": "true"])
        return response.options
    }

    func getClientConfig() async throws -> ClientConfigResponse {
        try await client.get(path: "config/client")
    }
}

struct ClientConfigResponse: Codable {
    let success: Bool
    let config: ClientConfig

    struct ClientConfig: Codable {
        let stripePublishableKey: String?
    }
}
