import SwiftUI

struct ListingDetailView: View {
    let listing: Listing

    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme
    @State private var showCheckout = false

    private var canBuy: Bool {
        guard authVM.isAuthenticated else { return false }
        guard listing.sellerId != authVM.user?.id else { return false }
        guard listing.status != "sold" else { return false }
        return true
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Image carousel
                TabView {
                    if let images = listing.images, !images.isEmpty {
                        ForEach(Array(images.enumerated()), id: \.offset) { _, img in
                            let url: URL? = {
                                if img.data.hasPrefix("http") {
                                    return URL(string: img.data)
                                } else if img.data.hasPrefix("data:") {
                                    return URL(string: img.data)
                                } else {
                                    return URL(string: "data:\(img.contentType ?? "image/jpeg");base64,\(img.data)")
                                }
                            }()

                            if let url = url {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    case .failure:
                                        imagePlaceholder(theme: theme)
                                    case .empty:
                                        ProgressView()
                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                            .background(theme.colors.border.opacity(0.3))
                                    @unknown default:
                                        imagePlaceholder(theme: theme)
                                    }
                                }
                            } else {
                                imagePlaceholder(theme: theme)
                            }
                        }
                    } else {
                        imagePlaceholder(theme: theme)
                    }
                }
                .tabViewStyle(.page)
                .frame(height: 300)

                VStack(alignment: .leading, spacing: theme.spacing.md) {
                    // Price
                    Text(listing.formattedPrice)
                        .font(.system(size: theme.typography.xl, weight: .bold))
                        .foregroundColor(theme.colors.primary)

                    // Title
                    Text(listing.title)
                        .font(.system(size: theme.typography.lg, weight: .semibold))
                        .foregroundColor(theme.colors.text)

                    // Buy Now button
                    if canBuy {
                        Button {
                            showCheckout = true
                        } label: {
                            HStack {
                                Image(systemName: "bag.fill")
                                Text("Buy Now")
                            }
                            .font(.system(size: theme.typography.md, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(theme.colors.primary)
                            .cornerRadius(theme.borderRadius.md)
                        }
                    } else if !authVM.isAuthenticated {
                        Button {
                            // TODO: Could present login sheet
                        } label: {
                            HStack {
                                Image(systemName: "person.crop.circle")
                                Text("Sign in to buy")
                            }
                            .font(.system(size: theme.typography.md, weight: .medium))
                            .foregroundColor(theme.colors.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(theme.colors.primary.opacity(0.1))
                            .cornerRadius(theme.borderRadius.md)
                        }
                    }

                    // Tags
                    if let tags = listing.tags, !tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.xs) {
                                ForEach(tags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.system(size: theme.typography.xs, weight: .medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(theme.colors.primary.opacity(0.1))
                                        .foregroundColor(theme.colors.primary)
                                        .cornerRadius(theme.borderRadius.full)
                                }
                            }
                        }
                    }

                    Divider()
                        .background(theme.colors.border)

                    // Description
                    Text("Description")
                        .font(.system(size: theme.typography.md, weight: .semibold))
                        .foregroundColor(theme.colors.text)

                    Text(listing.description)
                        .font(.system(size: theme.typography.sm))
                        .foregroundColor(theme.colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    // Seller info
                    if let author = listing.author {
                        Divider()
                            .background(theme.colors.border)

                        HStack(spacing: theme.spacing.sm) {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 32))
                                .foregroundColor(theme.colors.textSecondary)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Seller")
                                    .font(.system(size: theme.typography.xs))
                                    .foregroundColor(theme.colors.textSecondary)
                                Text(author)
                                    .font(.system(size: theme.typography.sm, weight: .medium))
                                    .foregroundColor(theme.colors.text)
                            }
                        }
                    }

                    // Listed date
                    if let createdAt = listing.createdAt {
                        HStack(spacing: theme.spacing.xs) {
                            Image(systemName: "clock")
                                .font(.system(size: theme.typography.sm))
                                .foregroundColor(theme.colors.textSecondary)
                            Text("Listed \(DateFormatting.relativeDate(from: createdAt))")
                                .font(.system(size: theme.typography.sm))
                                .foregroundColor(theme.colors.textSecondary)
                        }
                    }
                }
                .padding(theme.spacing.lg)
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCheckout) {
            CheckoutView(listing: listing)
        }
    }

    private func imagePlaceholder(theme: AppTheme) -> some View {
        Rectangle()
            .fill(theme.colors.border.opacity(0.3))
            .overlay(
                Image(systemName: "photo")
                    .font(.system(size: 32))
                    .foregroundColor(theme.colors.textSecondary.opacity(0.5))
            )
    }
}
