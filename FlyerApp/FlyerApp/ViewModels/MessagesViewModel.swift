import Foundation

struct MessageGroup: Identifiable {
    let id: String
    let dateLabel: String
    let messages: [Message]
}

@MainActor
class MessagesViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var groupedMessages: [MessageGroup] = []
    @Published var isLoading = false
    @Published var isSending = false
    @Published var messageText = ""
    @Published var error: String?

    func loadMessages(transactionId: String) async {
        isLoading = true
        error = nil

        do {
            messages = try await MessagesService.shared.getMessages(transactionId: transactionId)
            groupMessages()
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func sendMessage(transactionId: String) async {
        let content = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }

        isSending = true
        messageText = ""

        do {
            if let newMessage = try await MessagesService.shared.sendMessage(transactionId: transactionId, content: content) {
                messages.append(newMessage)
                groupMessages()
            }
        } catch {
            self.error = error.localizedDescription
            messageText = content // Restore text on failure
        }

        isSending = false
    }

    private func groupMessages() {
        var groups: [String: [Message]] = [:]
        var groupOrder: [String] = []

        for message in messages {
            let dateLabel = DateFormatting.groupByDate(message.createdAt)
            if groups[dateLabel] == nil {
                groupOrder.append(dateLabel)
            }
            groups[dateLabel, default: []].append(message)
        }

        groupedMessages = groupOrder.map { label in
            MessageGroup(id: label, dateLabel: label, messages: groups[label] ?? [])
        }
    }
}
