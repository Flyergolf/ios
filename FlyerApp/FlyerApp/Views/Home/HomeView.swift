import SwiftUI

struct HomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var marketplaceVM: MarketplaceViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @StateObject private var viewModel = HomeViewModel()

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.recentListings.isEmpty {
                    Color.clear.overlay(ProgressView()).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    homeContent(theme: theme)
                }
            }
            .background(theme.colors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    logoView(theme: theme)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        NavigationLink {
                            BuyView()
                        } label: {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(theme.colors.text)
                        }
                    }
                }
            }
            .task {
                await viewModel.loadHome(isAuthenticated: authVM.isAuthenticated)
            }
        }
    }

    // MARK: - Logo

    @ViewBuilder
    private func logoView(theme: AppTheme) -> some View {
        if let logoUrl = marketplaceVM.logoUrl, let url = URL(string: logoUrl) {
            AsyncImage(url: url) { image in
                image
                    .resizable()
                    .scaledToFit()
                    .frame(height: 32)
            } placeholder: {
                Text("Home")
                    .font(.system(size: theme.typography.lg, weight: .bold))
                    .foregroundColor(theme.colors.text)
            }
        } else {
            Text("Home")
                .font(.system(size: theme.typography.lg, weight: .bold))
                .foregroundColor(theme.colors.text)
        }
    }

    // MARK: - Content

    @ViewBuilder
    private func homeContent(theme: AppTheme) -> some View {
        ScrollView {
            VStack(spacing: theme.spacing.lg) {
                if marketplaceVM.homepageSections.isEmpty {
                    // Fallback: show default sections if config not loaded
                    defaultSections(theme: theme)
                } else {
                    // Config-driven: render sections in order from homepage_config
                    configDrivenSections(theme: theme)
                }

                // Empty state when nothing to show
                if viewModel.recentListings.isEmpty && viewModel.categories.isEmpty {
                    emptyState(theme: theme)
                }
            }
            .padding(.bottom, theme.spacing.lg)
        }
        .refreshable {
            await viewModel.refresh(isAuthenticated: authVM.isAuthenticated)
        }
    }

    // MARK: - Config-Driven Sections

    @ViewBuilder
    private func configDrivenSections(theme: AppTheme) -> some View {
        ForEach(marketplaceVM.homepageSections) { section in
            configSection(section, theme: theme)
        }
    }

    @ViewBuilder
    private func configSection(_ section: HomepageSectionConfig, theme: AppTheme) -> some View {
        switch section.name {
        case "Fly New Listings":
            if !viewModel.recentListings.isEmpty {
                listingSection(
                    title: section.title ?? "Fly new listings",
                    subtitle: section.subtitle ?? "Recent additions",
                    listings: viewModel.recentListings,
                    theme: theme
                )
            }

        case "Category Listings":
            ForEach(viewModel.categories) { category in
                if let listings = viewModel.categoryListings[category.value], !listings.isEmpty {
                    listingSection(
                        title: category.label,
                        subtitle: nil,
                        listings: listings,
                        theme: theme
                    )
                }
            }

        case "Your Listings":
            if authVM.isAuthenticated && !viewModel.myListings.isEmpty {
                listingSection(
                    title: section.title ?? "Your listings",
                    subtitle: section.subtitle ?? "See what you're selling",
                    listings: viewModel.myListings,
                    theme: theme
                )
            }

        case "Flyer's Picks":
            // Show recent listings as picks until AI endpoint is available
            if !viewModel.recentListings.isEmpty {
                listingSection(
                    title: section.title ?? "Flyer's picks",
                    subtitle: section.subtitle ?? "Our ai recommend's",
                    listings: Array(viewModel.recentListings.prefix(10)),
                    theme: theme
                )
            }

        case "Promoted Listings Carousel":
            // Placeholder: show first few listings as promoted until promoted endpoint exists
            if !viewModel.recentListings.isEmpty {
                promotedCarousel(
                    listings: Array(viewModel.recentListings.prefix(5)),
                    theme: theme
                )
            }

        case "Listing Favourites":
            // Requires favourites API - skip for now
            EmptyView()

        case "Seller Favourites":
            // Requires favourites users API - skip for now
            EmptyView()

        case "Flyer Shops":
            // Requires shops API - skip for now
            EmptyView()

        case "Offers from Sellers ":
            // Requires offers API - skip for now
            EmptyView()

        case "Admin Listings":
            // Requires admin check - skip for now
            EmptyView()

        case "From the Blog":
            // Requires blog/assets API - skip for now
            EmptyView()

        case "More from Flyer":
            // Requires articles/promo API - skip for now
            EmptyView()

        default:
            EmptyView()
        }
    }

    // MARK: - Default Sections (Fallback)

    @ViewBuilder
    private func defaultSections(theme: AppTheme) -> some View {
        if !viewModel.recentListings.isEmpty {
            listingSection(
                title: "Fly new listings",
                subtitle: "Recent additions",
                listings: viewModel.recentListings,
                theme: theme
            )
        }

        ForEach(viewModel.categories) { category in
            if let listings = viewModel.categoryListings[category.value], !listings.isEmpty {
                listingSection(
                    title: category.label,
                    subtitle: nil,
                    listings: listings,
                    theme: theme
                )
            }
        }

        if authVM.isAuthenticated && !viewModel.myListings.isEmpty {
            listingSection(
                title: "Your listings",
                subtitle: "See what you're selling",
                listings: viewModel.myListings,
                theme: theme
            )
        }
    }

    // MARK: - Promoted Carousel

    @ViewBuilder
    private func promotedCarousel(listings: [Listing], theme: AppTheme) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: theme.spacing.md) {
                ForEach(listings) { listing in
                    NavigationLink {
                        ListingDetailView(listing: listing)
                    } label: {
                        promotedCard(listing, theme: theme)
                    }
                }
            }
            .padding(.horizontal, theme.spacing.md)
        }
        .padding(.top, theme.spacing.sm)
    }

    @ViewBuilder
    private func promotedCard(_ listing: Listing, theme: AppTheme) -> some View {
        ZStack(alignment: .bottomLeading) {
            if let imageURL = listing.firstImageURL {
                AsyncImage(url: imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Rectangle()
                        .fill(theme.colors.border)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundColor(theme.colors.textSecondary)
                        )
                }
                .frame(width: 310, height: 190)
                .clipped()
            } else {
                Rectangle()
                    .fill(theme.colors.border.opacity(0.3))
                    .frame(width: 310, height: 190)
                    .overlay(
                        Image(systemName: "photo")
                            .font(.system(size: 32))
                            .foregroundColor(theme.colors.textSecondary)
                    )
            }

            // Overlay with title and price
            VStack(alignment: .leading, spacing: 4) {
                Text(listing.title)
                    .font(.system(size: theme.typography.md, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(listing.formattedPrice)
                    .font(.system(size: theme.typography.sm, weight: .semibold))
                    .foregroundColor(.white)
            }
            .padding(theme.spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [.clear, .black.opacity(0.7)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .cornerRadius(theme.borderRadius.lg)
    }

    // MARK: - Listing Section

    @ViewBuilder
    private func listingSection(title: String, subtitle: String?, listings: [Listing], theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            // Section header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: theme.typography.lg, weight: .bold))
                        .foregroundColor(theme.colors.text)

                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(theme.colors.textSecondary)
                    }
                }

                Spacer()

                NavigationLink {
                    BuyView()
                } label: {
                    Text("View all")
                        .font(.system(size: theme.typography.sm, weight: .medium))
                        .foregroundColor(theme.colors.primary)
                }
            }
            .padding(.horizontal, theme.spacing.md)

            // Horizontal scrollable listings
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.spacing.md) {
                    ForEach(listings) { listing in
                        NavigationLink {
                            ListingDetailView(listing: listing)
                        } label: {
                            homeListingCard(listing, theme: theme)
                        }
                    }
                }
                .padding(.horizontal, theme.spacing.md)
            }
        }
    }

    @ViewBuilder
    private func homeListingCard(_ listing: Listing, theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            // Image
            if let imageURL = listing.firstImageURL {
                AsyncImage(url: imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Rectangle()
                        .fill(theme.colors.border)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundColor(theme.colors.textSecondary)
                        )
                }
                .frame(width: 160, height: 160)
                .cornerRadius(theme.borderRadius.md)
                .clipped()
            } else {
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .fill(theme.colors.border.opacity(0.3))
                    .frame(width: 160, height: 160)
                    .overlay(
                        Image(systemName: "photo")
                            .font(.system(size: 24))
                            .foregroundColor(theme.colors.textSecondary)
                    )
            }

            // Title
            Text(listing.title)
                .font(.system(size: theme.typography.sm, weight: .medium))
                .foregroundColor(theme.colors.text)
                .lineLimit(1)
                .frame(width: 160, alignment: .leading)

            // Price
            Text(listing.formattedPrice)
                .font(.system(size: theme.typography.sm, weight: .bold))
                .foregroundColor(theme.colors.primary)
                .frame(width: 160, alignment: .leading)
        }
    }

    // MARK: - Empty State

    @ViewBuilder
    private func emptyState(theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.md) {
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundColor(theme.colors.textSecondary.opacity(0.5))

            Text("No listings yet")
                .font(.system(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)

            Text("Be the first to list an item!")
                .font(.system(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, theme.spacing.xl)
    }
}
