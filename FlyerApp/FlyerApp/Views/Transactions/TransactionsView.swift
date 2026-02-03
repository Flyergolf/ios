import SwiftUI

struct TransactionsView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @StateObject private var viewModel = TransactionsViewModel()

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        Group {
            if !authVM.isAuthenticated {
                InlineLoginView(
                    icon: "envelope",
                    title: "Sign in to view messages",
                    subtitle: "Log in to see your conversations and messages."
                )
            } else if viewModel.isLoading && viewModel.conversations.isEmpty && viewModel.transactions.isEmpty {
                Color.clear.overlay(ProgressView()).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                inboxContent(theme: theme)
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle("Inbox")
        .navigationBarTitleDisplayMode(.large)
        .task {
            if authVM.isAuthenticated {
                await viewModel.loadAll(userId: authVM.user?.id ?? "")
            }
        }
        .onChange(of: authVM.isAuthenticated) { authenticated in
            if authenticated {
                Task { await viewModel.loadAll(userId: authVM.user?.id ?? "") }
            }
        }
    }

    @ViewBuilder
    private func inboxContent(theme: AppTheme) -> some View {
        VStack(spacing: 0) {
            filterBar(theme: theme)

            if filteredItems.isEmpty {
                emptyState(theme: theme)
            } else {
                itemList(theme: theme)
            }
        }
    }

    private func filterBar(theme: AppTheme) -> some View {
        HStack(spacing: theme.spacing.sm) {
            ForEach(TransactionFilter.allCases, id: \.self) { filter in
                Button {
                    viewModel.filter = filter
                } label: {
                    Text(filter.rawValue)
                        .font(.system(size: theme.typography.sm, weight: .medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            viewModel.filter == filter
                                ? theme.colors.primary
                                : theme.colors.surface
                        )
                        .foregroundColor(
                            viewModel.filter == filter
                                ? .white
                                : theme.colors.text
                        )
                        .cornerRadius(theme.borderRadius.full)
                        .overlay(
                            RoundedRectangle(cornerRadius: theme.borderRadius.full)
                                .stroke(
                                    viewModel.filter == filter
                                        ? Color.clear
                                        : theme.colors.border,
                                    lineWidth: 1
                                )
                        )
                }
            }
            Spacer()
        }
        .padding(.horizontal, theme.spacing.md)
        .padding(.vertical, theme.spacing.sm)
    }

    private var filteredItems: [InboxItem] {
        var items: [InboxItem] = []

        // Add conversations as inbox items
        for conv in viewModel.conversations {
            let tx = viewModel.transactions.first(where: { $0.transactionId == conv.transactionId })
            let item = InboxItem(
                id: conv.transactionId,
                title: conv.transaction?.listing?.title ?? tx?.listing.title ?? "Conversation",
                otherPartyName: otherPartyName(for: conv),
                lastMessagePreview: conv.lastMessage?.content,
                lastMessageDate: conv.updatedAt ?? conv.lastMessage?.createdAt,
                unreadCount: conv.unreadCount ?? 0,
                imageURL: conv.transaction?.listing?.firstImageURL ?? tx?.listing.firstImageURL,
                state: conv.transaction?.state ?? tx?.currentState,
                transaction: tx
            )
            items.append(item)
        }

        // Add transactions without conversations
        for tx in viewModel.transactions {
            if !items.contains(where: { $0.id == tx.transactionId }) {
                let item = InboxItem(
                    id: tx.transactionId,
                    title: tx.listing.title ?? "Untitled",
                    otherPartyName: txOtherPartyName(tx),
                    lastMessagePreview: nil,
                    lastMessageDate: tx.updatedAt,
                    unreadCount: 0,
                    imageURL: tx.listing.firstImageURL,
                    state: tx.currentState,
                    transaction: tx
                )
                items.append(item)
            }
        }

        // Apply filter
        let filtered: [InboxItem]
        switch viewModel.filter {
        case .all:
            filtered = items
        case .purchases:
            filtered = items.filter { $0.transaction?.isPurchase == true }
        case .sales:
            filtered = items.filter { $0.transaction?.isSale == true }
        }

        // Sort by most recent
        return filtered.sorted { ($0.lastMessageDate ?? "") > ($1.lastMessageDate ?? "") }
    }

    private func itemList(theme: AppTheme) -> some View {
        List {
            ForEach(filteredItems) { item in
                NavigationLink {
                    if let transaction = item.transaction {
                        MessagesView(
                            transaction: transaction,
                            currentUserId: authVM.user?.id ?? ""
                        )
                    }
                } label: {
                    ConversationCardView(item: item)
                }
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .refreshable {
            await viewModel.loadAll(userId: authVM.user?.id ?? "")
        }
    }

    private func emptyState(theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.md) {
            Spacer()

            Image(systemName: "envelope.open")
                .font(.system(size: 48))
                .foregroundColor(theme.colors.textSecondary.opacity(0.5))

            Text(emptyTitle)
                .font(.system(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)

            Text(emptySubtitle)
                .font(.system(size: theme.typography.md))
                .foregroundColor(theme.colors.textSecondary)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(.horizontal, theme.spacing.lg)
    }

    private var emptyTitle: String {
        switch viewModel.filter {
        case .all: return "No chats"
        case .purchases: return "No purchases yet"
        case .sales: return "No sales yet"
        }
    }

    private var emptySubtitle: String {
        switch viewModel.filter {
        case .all: return "Your conversations will appear here"
        case .purchases: return "Items you buy will appear here"
        case .sales: return "Items you sell will appear here"
        }
    }

    private func otherPartyName(for conv: Conversation) -> String {
        let currentId = authVM.user?.id ?? ""
        return conv.participants?.first(where: { $0.id != currentId })?.name ?? "Unknown"
    }

    private func txOtherPartyName(_ tx: Transaction) -> String {
        let currentId = authVM.user?.id ?? ""
        if tx.customer.id == currentId {
            return tx.provider.name
        }
        return tx.customer.name
    }
}

// MARK: - Inbox Item

struct InboxItem: Identifiable {
    let id: String
    let title: String
    let otherPartyName: String
    let lastMessagePreview: String?
    let lastMessageDate: String?
    let unreadCount: Int
    let imageURL: URL?
    let state: String?
    let transaction: Transaction?
}

// MARK: - Conversation Card View

struct ConversationCardView: View {
    let item: InboxItem

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        HStack(spacing: theme.spacing.md) {
            // Listing image
            if let imageURL = item.imageURL {
                AsyncImage(url: imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Rectangle()
                        .fill(theme.colors.border)
                        .overlay(Image(systemName: "photo").foregroundColor(theme.colors.textSecondary))
                }
                .frame(width: 56, height: 56)
                .cornerRadius(theme.borderRadius.md)
                .clipped()
            } else {
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .fill(theme.colors.border)
                    .frame(width: 56, height: 56)
                    .overlay(Image(systemName: "photo").foregroundColor(theme.colors.textSecondary))
            }

            // Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.title)
                        .font(.system(size: theme.typography.md, weight: .semibold))
                        .foregroundColor(theme.colors.text)
                        .lineLimit(1)

                    Spacer()

                    if let dateStr = item.lastMessageDate {
                        Text(DateFormatting.relativeDate(from: dateStr))
                            .font(.system(size: theme.typography.xs))
                            .foregroundColor(theme.colors.textSecondary)
                    }
                }

                Text(item.otherPartyName)
                    .font(.system(size: theme.typography.sm))
                    .foregroundColor(theme.colors.textSecondary)
                    .lineLimit(1)

                HStack {
                    if let preview = item.lastMessagePreview {
                        Text(preview)
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(
                                item.unreadCount > 0
                                    ? theme.colors.text
                                    : theme.colors.textSecondary
                            )
                            .fontWeight(item.unreadCount > 0 ? .medium : .regular)
                            .lineLimit(1)
                    } else if let state = item.state {
                        Text(TransactionsViewModel.stateDisplayName(state))
                            .font(.system(size: theme.typography.xs, weight: .medium))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(TransactionsViewModel.stateColor(state).opacity(0.15))
                            .foregroundColor(TransactionsViewModel.stateColor(state))
                            .cornerRadius(theme.borderRadius.full)
                    }

                    Spacer()

                    if item.unreadCount > 0 {
                        Text("\(item.unreadCount)")
                            .font(.system(size: theme.typography.xs, weight: .bold))
                            .foregroundColor(.white)
                            .frame(minWidth: 22, minHeight: 22)
                            .background(theme.colors.primary)
                            .clipShape(Circle())
                    }
                }
            }
        }
        .padding(theme.spacing.md)
        .background(theme.colors.surface)
        .cornerRadius(theme.borderRadius.lg)
    }
}
