import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var marketplaceVM: MarketplaceViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        TabView {
            if marketplaceVM.isFeatureEnabled("homepage") {
                HomeView()
                    .tabItem {
                        Label("Home", systemImage: "house")
                    }
            }

            BuyView()
                .tabItem {
                    Label("Buy", systemImage: "magnifyingglass")
                }

            SellView()
                .tabItem {
                    Label("Sell", systemImage: "tag")
                }

            NavigationStack {
                TransactionsView()
            }
            .tabItem {
                Label("Inbox", systemImage: "envelope")
            }

            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label("Profile", systemImage: "person")
            }
        }
        .tint(theme.colors.primary)
        .onAppear {
            UITabBar.appearance().unselectedItemTintColor = UIColor(theme.colors.secondary)
        }
    }
}
