import SwiftUI

struct FavouritesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        VStack(spacing: theme.spacing.md) {
            Spacer()
            Image(systemName: "heart")
                .font(.outfit(size: 48))
                .foregroundColor(theme.colors.textSecondary.opacity(0.5))
            Text("No favourites yet")
                .font(.outfit(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)
            Text("Items you favourite will appear here")
                .font(.outfit(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(theme.spacing.lg)
        .frame(maxWidth: .infinity)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle("Favourites")
        .navigationBarTitleDisplayMode(.inline)
    }
}
