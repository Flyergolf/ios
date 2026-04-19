import SwiftUI

struct MessagesView: View {
    let transaction: Transaction
    let currentUserId: String

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @StateObject private var viewModel = MessagesViewModel()

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        VStack(spacing: 0) {
            // Messages list
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.groupedMessages) { group in
                            // Date header
                            Text(group.dateLabel)
                                .font(.outfit(size: theme.typography.xs, weight: .medium))
                                .foregroundColor(theme.colors.textSecondary)
                                .padding(.vertical, theme.spacing.sm)

                            ForEach(group.messages) { message in
                                MessageBubbleView(
                                    message: message,
                                    isCurrentUser: message.sender.id == currentUserId
                                )
                                .id(message.id)
                                .padding(.horizontal, theme.spacing.md)
                                .padding(.vertical, 2)
                            }
                        }
                    }
                    .padding(.vertical, theme.spacing.sm)
                }
                .onChange(of: viewModel.messages.count) { _ in
                    if let lastMessage = viewModel.messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()

            // Input bar
            inputBar(theme: theme)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(otherPartyName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text(otherPartyName)
                        .font(.outfit(size: theme.typography.md, weight: .semibold))
                    if let title = transaction.listing.title {
                        Text(title)
                            .font(.outfit(size: theme.typography.xs))
                            .foregroundColor(theme.colors.textSecondary)
                    }
                }
            }
        }
        .task {
            await viewModel.loadMessages(transactionId: transaction.transactionId)
        }
    }

    private func inputBar(theme: AppTheme) -> some View {
        HStack(spacing: theme.spacing.sm) {
            TextField("Type a message...", text: $viewModel.messageText, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(theme.colors.surface)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(theme.colors.border, lineWidth: 1)
                )
                .lineLimit(1...5)

            Button {
                Task {
                    await viewModel.sendMessage(transactionId: transaction.transactionId)
                }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.outfit(size: 32))
                    .foregroundColor(
                        canSend ? theme.colors.primary : theme.colors.textSecondary.opacity(0.3)
                    )
            }
            .disabled(!canSend || viewModel.isSending)
        }
        .padding(.horizontal, theme.spacing.md)
        .padding(.vertical, theme.spacing.sm)
        .background(theme.colors.surface)
    }

    private var canSend: Bool {
        !viewModel.messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var otherPartyName: String {
        if transaction.customer.id == currentUserId {
            return transaction.provider.name
        }
        return transaction.customer.name
    }
}
