import SwiftUI

@main
struct FlyerAppApp: App {
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var marketplaceVM = MarketplaceViewModel()
    @StateObject private var themeManager = ThemeManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authVM)
                .environmentObject(marketplaceVM)
                .environmentObject(themeManager)
                .preferredColorScheme(themeManager.preferredColorScheme)
                .task {
                    await marketplaceVM.loadOptions()
                    themeManager.applyMarketplaceTheme(
                        primaryHex: marketplaceVM.themePrimaryColor,
                        secondaryHex: marketplaceVM.themeSecondaryColor
                    )
                    await authVM.initializeSession()
                }
        }
    }
}
