import SwiftUI

struct OrderSummaryView: View {
    let listing: Listing
    let shippingRate: ShippingRate?
    let itemPrice: String
    let shippingPrice: String
    let totalPrice: String
    let theme: AppTheme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            // Listing preview
            HStack(spacing: theme.spacing.md) {
                if let url = listing.firstImageURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            Rectangle()
                                .fill(theme.colors.border.opacity(0.3))
                                .overlay(
                                    Image(systemName: "photo")
                                        .foregroundColor(theme.colors.textSecondary.opacity(0.5))
                                )
                        }
                    }
                    .frame(width: 64, height: 64)
                    .cornerRadius(theme.borderRadius.sm)
                    .clipped()
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(listing.title)
                        .font(.system(size: theme.typography.md, weight: .medium))
                        .foregroundColor(theme.colors.text)
                        .lineLimit(2)

                    if let author = listing.author {
                        Text("Sold by \(author)")
                            .font(.system(size: theme.typography.xs))
                            .foregroundColor(theme.colors.textSecondary)
                    }
                }

                Spacer()
            }

            Divider()
                .background(theme.colors.border)

            // Price breakdown
            priceRow(label: "Item price", value: itemPrice)

            if let rate = shippingRate {
                priceRow(label: "Shipping (\(rate.carrierName))", value: shippingPrice)
            }

            Divider()
                .background(theme.colors.border)

            HStack {
                Text("Total")
                    .font(.system(size: theme.typography.lg, weight: .bold))
                    .foregroundColor(theme.colors.text)
                Spacer()
                Text(totalPrice)
                    .font(.system(size: theme.typography.lg, weight: .bold))
                    .foregroundColor(theme.colors.primary)
            }
        }
        .padding(theme.spacing.lg)
        .background(theme.colors.surface)
        .cornerRadius(theme.borderRadius.lg)
        .overlay(
            RoundedRectangle(cornerRadius: theme.borderRadius.lg)
                .stroke(theme.colors.border, lineWidth: 1)
        )
    }

    private func priceRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: theme.typography.sm, weight: .medium))
                .foregroundColor(theme.colors.text)
        }
    }
}
