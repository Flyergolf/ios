import SwiftUI

struct RootView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        Group {
            if authVM.isInitializing {
                splashView(theme: theme)
            } else {
                MainTabView()
            }
        }
    }

    private func splashView(theme: AppTheme) -> some View {
        ZStack {
            theme.colors.background.ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.2)
                Text("Loading...")
                    .font(.subheadline)
                    .foregroundColor(theme.colors.textSecondary)
            }
        }
    }
}
