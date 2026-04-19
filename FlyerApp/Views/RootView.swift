import SwiftUI

struct RootView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var marketplaceVM: MarketplaceViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @State private var minimumTimeElapsed = false

    private var showSplash: Bool {
        !minimumTimeElapsed || authVM.isInitializing || marketplaceVM.isLoading
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        ZStack {
            MainTabView()
                .opacity(showSplash ? 0 : 1)

            if showSplash {
                splashView(theme: theme)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: showSplash)
        .task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            minimumTimeElapsed = true
        }
    }

    private func splashView(theme: AppTheme) -> some View {
        ZStack {
            theme.colors.primary.ignoresSafeArea()

            VStack(spacing: 32) {
                Image("FlyerLogoLockup")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 200)

                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.2)
            }
        }
    }
}
