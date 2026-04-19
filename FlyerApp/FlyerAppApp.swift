import SwiftUI
import StripePaymentSheet

@main
struct FlyerAppApp: App {
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var marketplaceVM = MarketplaceViewModel()
    @StateObject private var themeManager = ThemeManager()
    @StateObject private var navigationCoordinator = NavigationCoordinator()

    init() {
        // Register Outfit at runtime so we don't depend on UIAppFonts
        // being wired up correctly in Info.plist / build settings.
        FontRegistration.register()
        FontDiagnostics.logRegisteredOutfitFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authVM)
                .environmentObject(marketplaceVM)
                .environmentObject(themeManager)
                .environmentObject(navigationCoordinator)
                .preferredColorScheme(themeManager.preferredColorScheme)
                .task {
                    await marketplaceVM.loadOptions()
                    if let stripeKey = marketplaceVM.stripePublishableKey {
                        StripeAPI.defaultPublishableKey = stripeKey
                    }
                    themeManager.applyMarketplaceTheme(
                        primaryHex: marketplaceVM.themePrimaryColor,
                        secondaryHex: marketplaceVM.themeSecondaryColor
                    )
                    await authVM.initializeSession()
                }
        }
    }
}
