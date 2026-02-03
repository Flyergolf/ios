import SwiftUI

struct BuyView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme
    @StateObject private var viewModel = ListingsViewModel()

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        NavigationStack {
            VStack(spacing: 0) {
                // Sort picker
                HStack {
                    Spacer()
                    Menu {
                        ForEach(ListingSortOption.allCases, id: \.self) { option in
                            Button {
                                viewModel.sortOption = option
                                Task { await viewModel.searchListings() }
                            } label: {
                                HStack {
                                    Text(option.rawValue)
                                    if viewModel.sortOption == option {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.arrow.down")
                            Text(viewModel.sortOption.rawValue)
                                .font(.system(size: theme.typography.sm))
                        }
                        .foregroundColor(theme.colors.textSecondary)
                        .padding(.horizontal, theme.spacing.md)
                        .padding(.vertical, theme.spacing.sm)
                    }
                }

                // Content
                if viewModel.isLoading && viewModel.listings.isEmpty {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else if let error = viewModel.error, viewModel.listings.isEmpty {
                    Spacer()
                    VStack(spacing: theme.spacing.md) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 36))
                            .foregroundColor(theme.colors.warning)
                        Text(error)
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(theme.colors.textSecondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await viewModel.searchListings() }
                        }
                        .foregroundColor(theme.colors.primary)
                    }
                    .padding(theme.spacing.lg)
                    Spacer()
                } else if viewModel.listings.isEmpty {
                    Spacer()
                    VStack(spacing: theme.spacing.md) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 36))
                            .foregroundColor(theme.colors.textSecondary.opacity(0.5))
                        Text("No listings found")
                            .font(.system(size: theme.typography.md, weight: .medium))
                            .foregroundColor(theme.colors.textSecondary)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(viewModel.listings) { listing in
                                NavigationLink(destination: ListingDetailView(listing: listing)) {
                                    ListingCardView(listing: listing)
                                }
                                .buttonStyle(.plain)
                                .onAppear {
                                    if listing.id == viewModel.listings.last?.id {
                                        Task { await viewModel.loadMore() }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, theme.spacing.md)
                        .padding(.bottom, theme.spacing.lg)

                        if viewModel.isLoadingMore {
                            ProgressView()
                                .padding()
                        }
                    }
                    .refreshable {
                        await viewModel.refresh()
                    }
                }
            }
            .background(theme.colors.background.ignoresSafeArea())
            .navigationTitle("Buy")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $viewModel.searchText, prompt: "Search listings...")
            .onSubmit(of: .search) {
                Task { await viewModel.searchListings() }
            }
            .onChange(of: viewModel.searchText) { newValue in
                if newValue.isEmpty {
                    Task { await viewModel.searchListings() }
                }
            }
            .task {
                if viewModel.listings.isEmpty {
                    await viewModel.searchListings()
                }
            }
        }
    }
}
