import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var marketplaceVM: MarketplaceViewModel
    @Environment(\.colorScheme) var colorScheme

    @State private var showLogoutAlert = false
    @State private var showDeleteAlert = false

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        Group {
            if !authVM.isAuthenticated {
                InlineLoginView(
                    icon: "person.crop.circle",
                    title: "Sign in",
                    subtitle: "Log in to view your profile and settings."
                )
                .background(theme.colors.background.ignoresSafeArea())
                .navigationTitle("Profile")
                .navigationBarTitleDisplayMode(.large)
            } else {
                profileContent(theme: theme)
            }
        }
    }

    @ViewBuilder
    private func profileContent(theme: AppTheme) -> some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                // Header card
                profileHeader(theme: theme)

                // Selling section
                menuSection(title: "Selling", items: sellingItems, theme: theme)

                // Buying section
                menuSection(title: "Buying", items: buyingItems, theme: theme)

                // Settings section
                menuSection(title: "Settings", items: settingsItems, theme: theme)

                // Appearance
                appearanceSection(theme: theme)

                // Account section
                accountSection(theme: theme)
            }
            .padding(.horizontal, theme.spacing.md)
            .padding(.vertical, theme.spacing.md)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.large)
        .alert("Log Out", isPresented: $showLogoutAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Log Out", role: .destructive) {
                Task { await authVM.logout() }
            }
        } message: {
            Text("Are you sure you want to log out?")
        }
        .alert("Delete Account", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {}
        } message: {
            Text("Are you sure you want to delete your account? This action cannot be undone.")
        }
    }

    // MARK: - Header

    @ViewBuilder
    private func profileHeader(theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.md) {
            // Avatar with edit badge
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(theme.colors.primary.opacity(0.15))
                    .frame(width: 80, height: 80)
                    .overlay(
                        Text(initials)
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(theme.colors.primary)
                    )

                Circle()
                    .fill(theme.colors.surface)
                    .frame(width: 28, height: 28)
                    .overlay(
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(theme.colors.primary)
                    )
                    .overlay(
                        Circle().stroke(theme.colors.border, lineWidth: 1)
                    )
            }

            if let user = authVM.user {
                Text(user.displayName)
                    .font(.system(size: theme.typography.xl, weight: .bold))
                    .foregroundColor(theme.colors.text)

                Text(user.email)
                    .font(.system(size: theme.typography.sm))
                    .foregroundColor(theme.colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(theme.spacing.lg)
        .background(theme.colors.surface)
        .cornerRadius(theme.borderRadius.lg)
    }

    // MARK: - Menu Items

    private var sellingItems: [ProfileMenuItem] {
        [
            ProfileMenuItem(icon: "tag", title: "My listings", destination: .myListings),
            ProfileMenuItem(icon: "checkmark.circle", title: "Sold listings", destination: .soldListings),
            ProfileMenuItem(icon: "storefront", title: "Shop settings", destination: .placeholder("Shop Settings")),
        ]
    }

    private var buyingItems: [ProfileMenuItem] {
        [
            ProfileMenuItem(icon: "bag", title: "Orders", destination: .orders),
            ProfileMenuItem(icon: "heart", title: "Favourites", destination: .favourites),
        ]
    }

    private var settingsItems: [ProfileMenuItem] {
        [
            ProfileMenuItem(icon: "location", title: "Shipping address", destination: .shippingAddress),
            ProfileMenuItem(icon: "doc.plaintext", title: "Billing address", destination: .billingAddress),
            ProfileMenuItem(icon: "creditcard", title: "Payment details", destination: .paymentDetails),
            ProfileMenuItem(icon: "bell", title: "Notification preferences", destination: .placeholder("Notifications")),
            ProfileMenuItem(icon: "shippingbox", title: "Shipping preference", destination: .placeholder("Shipping Preference")),
            ProfileMenuItem(icon: "nosign", title: "Blocked users", destination: .placeholder("Blocked Users")),
        ]
    }

    @ViewBuilder
    private func menuSection(title: String, items: [ProfileMenuItem], theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title.uppercased())
                .font(.system(size: theme.typography.xs, weight: .semibold))
                .foregroundColor(theme.colors.textSecondary)
                .padding(.horizontal, theme.spacing.md)
                .padding(.bottom, theme.spacing.sm)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    NavigationLink {
                        destinationView(for: item.destination)
                    } label: {
                        menuRow(item: item, theme: theme)
                    }

                    if index < items.count - 1 {
                        Divider()
                            .padding(.leading, 48)
                    }
                }
            }
            .background(theme.colors.surface)
            .cornerRadius(theme.borderRadius.lg)
        }
    }

    @ViewBuilder
    private func menuRow(item: ProfileMenuItem, theme: AppTheme) -> some View {
        HStack(spacing: theme.spacing.md) {
            Image(systemName: item.icon)
                .font(.system(size: 16))
                .foregroundColor(theme.colors.primary)
                .frame(width: 24, alignment: .center)

            Text(item.title)
                .font(.system(size: theme.typography.md))
                .foregroundColor(theme.colors.text)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.colors.textSecondary.opacity(0.5))
        }
        .padding(.horizontal, theme.spacing.md)
        .padding(.vertical, 14)
    }

    // MARK: - Appearance

    @ViewBuilder
    private func appearanceSection(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("APPEARANCE")
                .font(.system(size: theme.typography.xs, weight: .semibold))
                .foregroundColor(theme.colors.textSecondary)
                .padding(.horizontal, theme.spacing.md)
                .padding(.bottom, theme.spacing.sm)

            VStack(spacing: theme.spacing.md) {
                Picker("Theme", selection: $themeManager.mode) {
                    Text("Light").tag(ThemeMode.light)
                    Text("Dark").tag(ThemeMode.dark)
                    Text("System").tag(ThemeMode.system)
                }
                .pickerStyle(.segmented)
            }
            .padding(theme.spacing.md)
            .background(theme.colors.surface)
            .cornerRadius(theme.borderRadius.lg)
        }
    }

    // MARK: - Account

    @ViewBuilder
    private func accountSection(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("ACCOUNT")
                .font(.system(size: theme.typography.xs, weight: .semibold))
                .foregroundColor(theme.colors.textSecondary)
                .padding(.horizontal, theme.spacing.md)
                .padding(.bottom, theme.spacing.sm)

            VStack(spacing: 0) {
                Button {
                    showDeleteAlert = true
                } label: {
                    HStack(spacing: theme.spacing.md) {
                        Image(systemName: "trash")
                            .font(.system(size: 16))
                            .foregroundColor(theme.colors.error)
                            .frame(width: 24, alignment: .center)

                        Text("Delete my account")
                            .font(.system(size: theme.typography.md))
                            .foregroundColor(theme.colors.error)

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(theme.colors.textSecondary.opacity(0.5))
                    }
                    .padding(.horizontal, theme.spacing.md)
                    .padding(.vertical, 14)
                }
            }
            .background(theme.colors.surface)
            .cornerRadius(theme.borderRadius.lg)

            // Logout button
            Button {
                showLogoutAlert = true
            } label: {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("Log Out")
                }
                .font(.system(size: theme.typography.md, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(theme.colors.error.opacity(0.1))
                .foregroundColor(theme.colors.error)
                .cornerRadius(theme.borderRadius.lg)
            }
            .padding(.top, theme.spacing.md)
        }
    }

    // MARK: - Destinations

    @ViewBuilder
    private func destinationView(for destination: ProfileDestination) -> some View {
        switch destination {
        case .myListings:
            MyListingsProfileView(type: .active)
        case .soldListings:
            MyListingsProfileView(type: .sold)
        case .orders:
            MyListingsProfileView(type: .orders)
        case .favourites:
            FavouritesView()
        case .shippingAddress:
            AddressFormView(type: .shipping)
        case .billingAddress:
            AddressFormView(type: .billing)
        case .paymentDetails:
            PaymentDetailsView()
        case .placeholder(let title):
            PlaceholderSettingsView(title: title)
        }
    }

    private var initials: String {
        guard let user = authVM.user else { return "?" }
        let first = user.firstName?.prefix(1) ?? ""
        let last = user.lastName?.prefix(1) ?? ""
        let result = "\(first)\(last)"
        return result.isEmpty ? String(user.email.prefix(1)).uppercased() : result.uppercased()
    }
}

// MARK: - Models

enum ProfileDestination {
    case myListings, soldListings, orders, favourites
    case shippingAddress, billingAddress, paymentDetails
    case placeholder(String)
}

struct ProfileMenuItem: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let destination: ProfileDestination
}
