import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var marketplaceVM: MarketplaceViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator
    @Environment(\.colorScheme) var colorScheme

    private var homeTabIndex: Int {
        marketplaceVM.isFeatureEnabled("homepage") ? 0 : -1
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)
        let hasHome = marketplaceVM.isFeatureEnabled("homepage")

        TabView(selection: $navigationCoordinator.selectedTab) {
            if hasHome {
                HomeView()
                    .tabItem {
                        Label("Home", systemImage: "house")
                    }
                    .tag(0)
            }

            BuyView()
                .tabItem {
                    Label("Buy", systemImage: "magnifyingglass")
                }
                .tag(hasHome ? 1 : 0)

            SellView()
                .tabItem {
                    Label("Sell", systemImage: "tag")
                }
                .tag(hasHome ? 2 : 1)

            NavigationStack {
                TransactionsView()
            }
            .tabItem {
                Label("Inbox", systemImage: "envelope")
            }
            .tag(hasHome ? 3 : 2)

            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label("Profile", systemImage: "person")
            }
            .tag(hasHome ? 4 : 3)
        }
        .tint(theme.colors.primary)
        .onAppear {
            UITabBar.appearance().unselectedItemTintColor = UIColor(theme.colors.secondary)
        }
    }
}
