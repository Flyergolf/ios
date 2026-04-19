import SwiftUI

struct ListingCardView: View {
    let listing: Listing

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        VStack(alignment: .leading, spacing: 0) {
            // Image
            GeometryReader { geo in
                if let imageURL = listing.firstImageURL {
                    AsyncImage(url: imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                        case .failure:
                            imagePlaceholder(theme: theme)
                                .frame(width: geo.size.width, height: geo.size.height)
                        case .empty:
                            ProgressView()
                                .frame(width: geo.size.width, height: geo.size.height)
                                .background(theme.colors.border.opacity(0.3))
                        @unknown default:
                            imagePlaceholder(theme: theme)
                                .frame(width: geo.size.width, height: geo.size.height)
                        }
                    }
                } else {
                    imagePlaceholder(theme: theme)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .clipped()

            // Details
            VStack(alignment: .leading, spacing: theme.spacing.sm * 0.5) {
                Text(listing.title)
                    .font(.outfit(size: 18))
                    .foregroundColor(theme.colors.text)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)

                Text(listing.formattedPrice)
                    .font(.outfit(size: theme.typography.sm, weight: .black))
                    .foregroundColor(theme.colors.primary)
            }
            .padding(theme.spacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(theme.colors.surface)
        .cornerRadius(theme.borderRadius.lg)
        .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
    }

    private func imagePlaceholder(theme: AppTheme) -> some View {
        Rectangle()
            .fill(theme.colors.border.opacity(0.3))
            .overlay(
                Image(systemName: "photo")
                    .font(.outfit(size: 24))
                    .foregroundColor(theme.colors.textSecondary.opacity(0.5))
            )
    }
}
