import SwiftUI

struct TransactionCardView: View {
    let transaction: Transaction
    let currentUserId: String

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        HStack(spacing: theme.spacing.md) {
            // Listing image
            if let imageURL = transaction.listing.firstImageURL {
                AsyncImage(url: imageURL) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Rectangle()
                        .fill(theme.colors.border)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundColor(theme.colors.textSecondary)
                        )
                }
                .frame(width: 60, height: 60)
                .cornerRadius(theme.borderRadius.md)
                .clipped()
            } else {
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .fill(theme.colors.border)
                    .frame(width: 60, height: 60)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(theme.colors.textSecondary)
                    )
            }

            // Details
            VStack(alignment: .leading, spacing: 4) {
                // Title
                Text(transaction.listing.title ?? "Untitled")
                    .font(.system(size: theme.typography.md, weight: .semibold))
                    .foregroundColor(theme.colors.text)
                    .lineLimit(1)

                // Other party
                HStack(spacing: 4) {
                    Text(roleLabel)
                        .font(.system(size: theme.typography.sm))
                        .foregroundColor(theme.colors.textSecondary)
                    Text(otherPartyName)
                        .font(.system(size: theme.typography.sm, weight: .medium))
                        .foregroundColor(theme.colors.text)
                        .lineLimit(1)
                }

                // State badge + price
                HStack {
                    Text(TransactionsViewModel.stateDisplayName(transaction.currentState))
                        .font(.system(size: theme.typography.xs, weight: .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(TransactionsViewModel.stateColor(transaction.currentState).opacity(0.15))
                        .foregroundColor(TransactionsViewModel.stateColor(transaction.currentState))
                        .cornerRadius(theme.borderRadius.full)

                    Spacer()

                    if let price = transaction.listing.price {
                        Text(price.formatted)
                            .font(.system(size: theme.typography.sm, weight: .semibold))
                            .foregroundColor(theme.colors.text)
                    }
                }
            }

            // Right side: time + message count
            VStack(alignment: .trailing, spacing: 6) {
                Text(DateFormatting.relativeDate(from: transaction.updatedAt))
                    .font(.system(size: theme.typography.xs))
                    .foregroundColor(theme.colors.textSecondary)

                if let count = transaction.messageCount, count > 0 {
                    Text("\(count)")
                        .font(.system(size: theme.typography.xs, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 22, height: 22)
                        .background(theme.colors.primary)
                        .clipShape(Circle())
                }

                Spacer()
            }
        }
        .padding(theme.spacing.md)
        .background(theme.colors.surface)
        .cornerRadius(theme.borderRadius.lg)
    }

    private var otherPartyName: String {
        if transaction.customer.id == currentUserId {
            return transaction.provider.name
        }
        return transaction.customer.name
    }

    private var roleLabel: String {
        if transaction.customer.id == currentUserId {
            return "From"
        }
        return "To"
    }
}
