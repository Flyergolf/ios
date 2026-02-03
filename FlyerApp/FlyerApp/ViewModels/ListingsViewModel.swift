import Foundation
import SwiftUI

enum ListingSortOption: String, CaseIterable {
    case newest = "Newest"
    case priceLow = "Price: Low to High"
    case priceHigh = "Price: High to Low"

    var sortBy: String {
        switch self {
        case .newest: return "createdAt"
        case .priceLow, .priceHigh: return "price"
        }
    }

    var sortOrder: String {
        switch self {
        case .newest, .priceHigh: return "desc"
        case .priceLow: return "asc"
        }
    }
}

@MainActor
class ListingsViewModel: ObservableObject {
    @Published var listings: [Listing] = []
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var searchText = ""
    @Published var sortOption: ListingSortOption = .newest
    @Published var error: String?

    private var currentPage = 1
    private var totalPages = 1
    private let pageSize = 20

    var canLoadMore: Bool {
        currentPage < totalPages && !isLoadingMore
    }

    func searchListings() async {
        currentPage = 1
        isLoading = true
        error = nil

        do {
            let result = try await ListingsService.shared.searchListings(
                query: searchText.isEmpty ? nil : searchText,
                sortBy: sortOption.sortBy,
                sortOrder: sortOption.sortOrder,
                page: 1,
                limit: pageSize
            )
            listings = result.listings
            totalPages = result.pages
            currentPage = result.page
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func loadMore() async {
        guard canLoadMore else { return }
        isLoadingMore = true

        let nextPage = currentPage + 1
        do {
            let result = try await ListingsService.shared.searchListings(
                query: searchText.isEmpty ? nil : searchText,
                sortBy: sortOption.sortBy,
                sortOrder: sortOption.sortOrder,
                page: nextPage,
                limit: pageSize
            )
            listings.append(contentsOf: result.listings)
            totalPages = result.pages
            currentPage = result.page
        } catch {
            self.error = error.localizedDescription
        }

        isLoadingMore = false
    }

    func refresh() async {
        await searchListings()
    }
}
