import SwiftUI

struct ListingDetailView: View {
    let listing: Listing

    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss
    @State private var showCheckout = false
    @State private var carouselIndex: Int = 0
    @State private var showLightbox = false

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
                // Image carousel — extends to top of screen behind Dynamic Island
                ZStack(alignment: .topLeading) {
                TabView(selection: $carouselIndex) {
                    if let images = listing.images, !images.isEmpty {
                        ForEach(Array(images.enumerated()), id: \.offset) { index, img in
                            let url: URL? = {
                                if img.data.hasPrefix("http") {
                                    return URL(string: img.data)
                                } else if img.data.hasPrefix("data:") {
                                    return URL(string: img.data)
                                } else {
                                    return URL(string: "data:\(img.contentType ?? "image/jpeg");base64,\(img.data)")
                                }
                            }()

                            Group {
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
                            .contentShape(Rectangle())
                            .onTapGesture {
                                carouselIndex = index
                                showLightbox = true
                            }
                            .tag(index)
                        }
                    } else {
                        imagePlaceholder(theme: theme)
                    }
                }
                .tabViewStyle(.page)
                .frame(height: 360)

                // Back button overlaid on image
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.outfit(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(10)
                        .background(.black.opacity(0.35))
                        .clipShape(Circle())
                }
                .padding(.top, 60)
                .padding(.leading, 16)
                } // end ZStack

                VStack(alignment: .leading, spacing: theme.spacing.md) {
                    // Title
                    Text(listing.title)
                        .font(.outfit(size: 22, weight: .black))
                        .foregroundColor(theme.colors.text)

                    // Price
                    Text(listing.formattedPrice)
                        .font(.outfit(size: theme.typography.md, weight: .bold))
                        .foregroundColor(theme.colors.primary)

                    // Buy Now button
                    if canBuy {
                        Button {
                            showCheckout = true
                        } label: {
                            HStack {
                                Image(systemName: "bag.fill")
                                Text("Buy Now")
                            }
                            .font(.outfit(size: theme.typography.md, weight: .semibold))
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
                            .font(.outfit(size: theme.typography.md, weight: .medium))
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
                                        .font(.outfit(size: theme.typography.xs, weight: .medium))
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
                        .font(.outfit(size: theme.typography.md, weight: .semibold))
                        .foregroundColor(theme.colors.text)

                    Text(listing.description)
                        .font(.outfit(size: theme.typography.sm))
                        .foregroundColor(theme.colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    // Seller info
                    if let author = listing.author {
                        Divider()
                            .background(theme.colors.border)

                        HStack(spacing: theme.spacing.sm) {
                            Image(systemName: "person.circle.fill")
                                .font(.outfit(size: 32))
                                .foregroundColor(theme.colors.textSecondary)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Seller")
                                    .font(.outfit(size: theme.typography.xs))
                                    .foregroundColor(theme.colors.textSecondary)
                                Text(author)
                                    .font(.outfit(size: theme.typography.sm, weight: .medium))
                                    .foregroundColor(theme.colors.text)
                            }
                        }
                    }

                    // Listed date
                    if let createdAt = listing.createdAt {
                        HStack(spacing: theme.spacing.xs) {
                            Image(systemName: "clock")
                                .font(.outfit(size: theme.typography.sm))
                                .foregroundColor(theme.colors.textSecondary)
                            Text("Listed \(DateFormatting.relativeDate(from: createdAt))")
                                .font(.outfit(size: theme.typography.sm))
                                .foregroundColor(theme.colors.textSecondary)
                        }
                    }
                }
                .padding(theme.spacing.lg)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .sheet(isPresented: $showCheckout) {
            CheckoutView(listing: listing)
        }
        .fullScreenCover(isPresented: $showLightbox) {
            if let images = listing.images, !images.isEmpty {
                LightboxView(
                    images: images,
                    selectedIndex: $carouselIndex,
                    onDismiss: { showLightbox = false }
                )
            }
        }
    }

    private func imagePlaceholder(theme: AppTheme) -> some View {
        Rectangle()
            .fill(theme.colors.border.opacity(0.3))
            .overlay(
                Image(systemName: "photo")
                    .font(.outfit(size: 32))
                    .foregroundColor(theme.colors.textSecondary.opacity(0.5))
            )
    }
}
