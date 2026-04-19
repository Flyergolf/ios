import SwiftUI

struct ShippingRateRow: View {
    let rate: ShippingRate
    let isSelected: Bool
    let theme: AppTheme
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: theme.spacing.md) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundColor(isSelected ? theme.colors.primary : theme.colors.textSecondary)
                    .font(.outfit(size: 22))

                VStack(alignment: .leading, spacing: 2) {
                    Text(rate.carrierName)
                        .font(.outfit(size: theme.typography.md, weight: .medium))
                        .foregroundColor(theme.colors.text)
                    Text(rate.name)
                        .font(.outfit(size: theme.typography.sm))
                        .foregroundColor(theme.colors.textSecondary)
                }

                Spacer()

                Text(rate.formattedPrice)
                    .font(.outfit(size: theme.typography.md, weight: .bold))
                    .foregroundColor(theme.colors.text)
            }
            .padding(theme.spacing.md)
            .background(isSelected ? theme.colors.primary.opacity(0.05) : theme.colors.surface)
            .cornerRadius(theme.borderRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .stroke(isSelected ? theme.colors.primary : theme.colors.border, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}
