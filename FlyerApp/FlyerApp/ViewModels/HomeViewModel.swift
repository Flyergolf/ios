import Foundation

@MainActor
class HomeViewModel: ObservableObject {
    @Published var recentListings: [Listing] = []
    @Published var categoryListings: [String: [Listing]] = [:]
    @Published var categories: [Category] = []
    @Published var myListings: [Listing] = []
    @Published var isLoading = true
    @Published var error: String?

    func loadHome(isAuthenticated: Bool) async {
        isLoading = true
        error = nil

        async let recentTask = loadRecentListings()
        async let categoriesTask = loadCategories()

        await recentTask
        await categoriesTask

        // Load category listings after categories are loaded
        await loadCategoryListings()

        if isAuthenticated {
            await loadMyListings()
        }

        isLoading = false
    }

    func refresh(isAuthenticated: Bool) async {
        await loadHome(isAuthenticated: isAuthenticated)
    }

    private func loadRecentListings() async {
        do {
            let data = try await ListingsService.shared.searchListings(limit: 20)
            recentListings = data.listings
        } catch {
            recentListings = []
        }
    }

    private func loadCategories() async {
        do {
            categories = try await ListingsService.shared.getCategories()
        } catch {
            categories = []
        }
    }

    private func loadCategoryListings() async {
        for category in categories {
            do {
                let data = try await ListingsService.shared.searchListings(
                    limit: 10,
                    category1: category.value
                )
                if !data.listings.isEmpty {
                    categoryListings[category.value] = data.listings
                }
            } catch {
                // Skip categories that fail
            }
        }
    }

    private func loadMyListings() async {
        do {
            myListings = try await ListingsService.shared.getMyListings(status: "published")
        } catch {
            myListings = []
        }
    }
}
