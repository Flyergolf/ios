import Foundation

class MessagesService {
    static let shared = MessagesService()
    private let client = APIClient.shared

    func getMessages(transactionId: String) async throws -> [Message] {
        let response: MessagesResponse = try await client.get(
            path: "messages",
            params: ["transactionId": transactionId]
        )
        return response.messages
    }

    func sendMessage(transactionId: String, content: String) async throws -> Message? {
        let body = SendMessageRequest(
            transactionId: transactionId,
            content: content,
            marketplaceId: AppConfig.marketplaceId
        )
        let response: SendMessageResponse = try await client.request(
            .POST,
            path: "messages",
            body: body,
            includeMarketplaceId: false
        )
        return response.message
    }

    func getConversations() async throws -> [Conversation] {
        let response: ConversationsResponse = try await client.get(
            path: "messages/conversations",
            params: ["limit": "50"]
        )
        return response.conversations
    }

    func markRead(transactionId: String) async throws {
        struct MarkReadBody: Encodable {
            let transactionId: String
            let marketplaceId: String
        }
        let _: SendMessageResponse = try await client.request(
            .PATCH,
            path: "messages/mark-read",
            body: MarkReadBody(transactionId: transactionId, marketplaceId: AppConfig.marketplaceId),
            includeMarketplaceId: false
        )
    }

    func getUnreadCount() async throws -> Int {
        let response: UnreadCountResponse = try await client.get(path: "messages/unread-count")
        return response.unreadCount ?? 0
    }
}
