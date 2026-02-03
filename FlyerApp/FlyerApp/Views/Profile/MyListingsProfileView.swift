import SwiftUI

enum MyListingsType {
    case active, sold, orders

    var title: String {
        switch self {
        case .active: return "My Listings"
        case .sold: return "Sold Listings"
        case .orders: return "Orders"
        }
    }

    var emptyIcon: String {
        switch self {
        case .active: return "tag"
        case .sold: return "checkmark.circle"
        case .orders: return "bag"
        }
    }

    var emptyTitle: String {
        switch self {
        case .active: return "No active listings"
        case .sold: return "No sold listings"
        case .orders: return "No orders yet"
        }
    }

    var emptySubtitle: String {
        switch self {
        case .active: return "Your active listings will appear here"
        case .sold: return "Listings you've sold will appear here"
        case .orders: return "Items you've purchased will appear here"
        }
    }

    var apiStatus: String? {
        switch self {
        case .active: return "published"
        case .sold: return "sold"
        case .orders: return nil
        }
    }
}

@MainActor
class MyListingsProfileViewModel: ObservableObject {
    @Published var listings: [Listing] = []
    @Published var isLoading = false
    @Published var error: String?

    func load(type: MyListingsType) async {
        isLoading = true
        error = nil
        do {
            listings = try await ListingsService.shared.getMyListings(status: type.apiStatus)
        } catch let apiError as APIError {
            if case .unauthorized = apiError {
                listings = []
            } else {
                self.error = apiError.localizedDescription
            }
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }
}

struct MyListingsProfileView: View {
    let type: MyListingsType

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme
    @StateObject private var viewModel = MyListingsProfileViewModel()

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        Group {
            if viewModel.isLoading && viewModel.listings.isEmpty {
                Color.clear.overlay(ProgressView()).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                errorView(error, theme: theme)
            } else if viewModel.listings.isEmpty {
                emptyView(theme: theme)
            } else {
                listContent(theme: theme)
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(type.title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.load(type: type)
        }
    }

    @ViewBuilder
    private func listContent(theme: AppTheme) -> some View {
        ScrollView {
            LazyVStack(spacing: theme.spacing.md) {
                ForEach(viewModel.listings) { listing in
                    listingRow(listing, theme: theme)
                }
            }
            .padding(theme.spacing.md)
        }
        .refreshable {
            await viewModel.load(type: type)
        }
    }

    @ViewBuilder
    private func listingRow(_ listing: Listing, theme: AppTheme) -> some View {
        HStack(spacing: theme.spacing.md) {
            // Image
            if let imageURL = listing.firstImageURL {
                AsyncImage(url: imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Rectangle()
                        .fill(theme.colors.border)
                        .overlay(Image(systemName: "photo").foregroundColor(theme.colors.textSecondary))
                }
                .frame(width: 70, height: 70)
                .cornerRadius(theme.borderRadius.md)
                .clipped()
            } else {
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .fill(theme.colors.border.opacity(0.3))
                    .frame(width: 70, height: 70)
                    .overlay(Image(systemName: "photo").foregroundColor(theme.colors.textSecondary))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(listing.title)
                    .font(.system(size: theme.typography.md, weight: .semibold))
                    .foregroundColor(theme.colors.text)
                    .lineLimit(1)

                Text(listing.formattedPrice)
                    .font(.system(size: theme.typography.sm, weight: .medium))
                    .foregroundColor(theme.colors.primary)

                if let status = listing.status {
                    Text(status.capitalized)
                        .font(.system(size: theme.typography.xs, weight: .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(statusColor(status, theme: theme).opacity(0.15))
                        .foregroundColor(statusColor(status, theme: theme))
                        .cornerRadius(theme.borderRadius.full)
                }
            }

            Spacer()

            if let date = listing.createdAt {
                Text(DateFormatting.relativeDate(from: date))
                    .font(.system(size: theme.typography.xs))
                    .foregroundColor(theme.colors.textSecondary)
            }
        }
        .padding(theme.spacing.md)
        .background(theme.colors.surface)
        .cornerRadius(theme.borderRadius.lg)
    }

    @ViewBuilder
    private func emptyView(theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.md) {
            Spacer()
            Image(systemName: type.emptyIcon)
                .font(.system(size: 48))
                .foregroundColor(theme.colors.textSecondary.opacity(0.5))
            Text(type.emptyTitle)
                .font(.system(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)
            Text(type.emptySubtitle)
                .font(.system(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(theme.spacing.lg)
    }

    @ViewBuilder
    private func errorView(_ error: String, theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.md) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 36))
                .foregroundColor(theme.colors.warning)
            Text(error)
                .font(.system(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
            Button("Retry") {
                Task { await viewModel.load(type: type) }
            }
            .foregroundColor(theme.colors.primary)
            Spacer()
        }
        .padding(theme.spacing.lg)
    }

    private func statusColor(_ status: String, theme: AppTheme) -> Color {
        switch status {
        case "published": return theme.colors.success
        case "draft": return theme.colors.warning
        case "sold": return theme.colors.info
        case "archived": return theme.colors.textSecondary
        default: return theme.colors.textSecondary
        }
    }
}
