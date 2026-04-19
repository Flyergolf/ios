import Foundation

@MainActor
class SellViewModel: ObservableObject {
    @Published var listings: [Listing] = []
    @Published var isLoading = false
    @Published var isRefreshing = false
    @Published var error: String?

    func loadMyListings() async {
        isLoading = true
        error = nil

        do {
            listings = try await ListingsService.shared.getMyListings()
        } catch let apiError as APIError {
            if case .unauthorized = apiError {
                // User session may have expired - don't show as error
                listings = []
            } else {
                self.error = apiError.localizedDescription
            }
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
        isRefreshing = false
    }

    func refresh() async {
        isRefreshing = true
        await loadMyListings()
    }
}
