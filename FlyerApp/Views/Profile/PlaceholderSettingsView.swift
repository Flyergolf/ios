import SwiftUI

struct PlaceholderSettingsView: View {
    let title: String

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        VStack(spacing: theme.spacing.md) {
            Spacer()
            Image(systemName: "wrench.and.screwdriver")
                .font(.outfit(size: 48))
                .foregroundColor(theme.colors.textSecondary.opacity(0.5))
            Text("Coming soon")
                .font(.outfit(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)
            Text("\(title) will be available in a future update.")
                .font(.outfit(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(theme.spacing.lg)
        .frame(maxWidth: .infinity)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
