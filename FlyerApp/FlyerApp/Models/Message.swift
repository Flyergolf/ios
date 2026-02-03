import Foundation

struct Message: Codable, Identifiable {
    let messageId: String
    let transactionId: String
    let content: String
    let sender: MessageSender
    let createdAt: String
    var updatedAt: String?

    var id: String { messageId }

    var date: Date? {
        DateFormatting.parseISO(createdAt)
    }
}

struct MessageSender: Codable {
    let id: String
    var displayName: String?
    var email: String?
    var avatar: String?

    var name: String {
        displayName ?? email ?? "Unknown"
    }
}

struct MessagesResponse: Codable {
    let messages: [Message]
}

struct SendMessageRequest: Codable {
    let transactionId: String
    let content: String
    let marketplaceId: String
}

struct SendMessageResponse: Codable {
    let message: Message?
    var success: Bool?
}

// MARK: - Conversations

struct Conversation: Codable, Identifiable {
    let transactionId: String
    var participants: [ConversationParticipant]?
    var lastMessage: ConversationLastMessage?
    var unreadCount: Int?
    var totalMessages: Int?
    var updatedAt: String?
    var transaction: ConversationTransaction?

    var id: String { transactionId }
}

struct ConversationParticipant: Codable {
    let id: String
    var displayName: String?
    var email: String?

    var name: String {
        displayName ?? email ?? "Unknown"
    }
}

struct ConversationLastMessage: Codable {
    var messageId: String?
    var content: String?
    var sender: MessageSender?
    var createdAt: String?
}

struct ConversationTransaction: Codable {
    var id: String?
    var state: String?
    var listing: ConversationListing?
}

struct ConversationListing: Codable {
    var id: String?
    var title: String?
    var images: [ListingImage]?

    var firstImageURL: URL? {
        guard let urlString = images?.first?.url else { return nil }
        return URL(string: urlString)
    }
}

struct ConversationsResponse: Codable {
    let conversations: [Conversation]
    var total: Int?
}

struct UnreadCountResponse: Codable {
    var unreadCount: Int?
    var conversationsWithUnread: Int?
}
