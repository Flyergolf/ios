import SwiftUI
import StripePaymentSheet

struct CheckoutView: View {
    let listing: Listing

    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator
    @EnvironmentObject var marketplaceVM: MarketplaceViewModel
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss

    @StateObject private var viewModel: CheckoutViewModel

    init(listing: Listing) {
        self.listing = listing
        self._viewModel = StateObject(wrappedValue: CheckoutViewModel(listing: listing))
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        NavigationStack {
            ZStack {
                theme.colors.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Step indicator
                    stepIndicator(theme: theme)

                    // Content
                    ScrollView {
                        VStack(alignment: .leading, spacing: theme.spacing.lg) {
                            // Error banner
                            if let error = viewModel.error {
                                errorBanner(error, theme: theme)
                            }

                            switch viewModel.currentStep {
                            case .shipping:
                                shippingAddressStep(theme: theme)
                            case .shippingMethod:
                                shippingMethodStep(theme: theme)
                            case .review:
                                reviewStep(theme: theme)
                            case .payment:
                                paymentStep(theme: theme)
                            case .confirmation:
                                confirmationStep(theme: theme)
                            }
                        }
                        .padding(theme.spacing.lg)
                    }
                }

                // Processing overlay
                if viewModel.isProcessing {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    VStack(spacing: theme.spacing.md) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Processing...")
                            .font(.outfit(size: theme.typography.sm, weight: .medium))
                            .foregroundColor(theme.colors.text)
                    }
                    .padding(theme.spacing.xl)
                    .background(theme.colors.surface)
                    .cornerRadius(theme.borderRadius.lg)
                }
            }
            .navigationTitle("Checkout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if viewModel.currentStep == .shipping {
                        Button("Cancel") { dismiss() }
                            .foregroundColor(theme.colors.primary)
                    } else if viewModel.currentStep != .confirmation {
                        Button {
                            viewModel.goBack()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("Back")
                            }
                            .foregroundColor(theme.colors.primary)
                        }
                    }
                }
            }
            .interactiveDismissDisabled(viewModel.isProcessing)
        }
        .task {
            await viewModel.loadSavedAddress()
        }
    }

    // MARK: - Step Indicator

    @ViewBuilder
    private func stepIndicator(theme: AppTheme) -> some View {
        let steps: [CheckoutStep] = [.shipping, .shippingMethod, .review]
        let currentIndex = viewModel.currentStep.rawValue

        HStack(spacing: theme.spacing.xs) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                Circle()
                    .fill(index <= currentIndex ? theme.colors.primary : theme.colors.border)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.vertical, theme.spacing.sm)
    }

    // MARK: - Step 1: Shipping Address

    @ViewBuilder
    private func shippingAddressStep(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            Text("Shipping Address")
                .font(.outfit(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)

            addressField("Address Line 1", text: $viewModel.line1, required: true, placeholder: "Street address", theme: theme)
            addressField("Address Line 2", text: $viewModel.line2, required: false, placeholder: "Flat, unit, etc.", theme: theme)
            addressField("City", text: $viewModel.city, required: true, placeholder: "City or town", theme: theme)
            addressField("County / State", text: $viewModel.state, required: false, placeholder: "County or state", theme: theme)
            addressField("Postal Code", text: $viewModel.postalCode, required: true, placeholder: "Postal code", theme: theme)
            addressField("Country", text: $viewModel.country, required: true, placeholder: "Country", theme: theme)

            Button {
                viewModel.proceedToShippingMethod()
                Task {
                    await viewModel.loadShippingRates(sellerPostalCode: nil)
                }
            } label: {
                Text("Continue")
                    .font(.outfit(size: theme.typography.md, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(viewModel.isAddressValid ? theme.colors.primary : theme.colors.textSecondary)
                    .cornerRadius(theme.borderRadius.md)
            }
            .disabled(!viewModel.isAddressValid)
        }
    }

    // MARK: - Step 2: Shipping Method

    @ViewBuilder
    private func shippingMethodStep(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            Text("Shipping Method")
                .font(.outfit(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)

            if viewModel.isLoadingRates {
                HStack {
                    Spacer()
                    VStack(spacing: theme.spacing.md) {
                        ProgressView()
                        Text("Loading shipping options...")
                            .font(.outfit(size: theme.typography.sm))
                            .foregroundColor(theme.colors.textSecondary)
                    }
                    Spacer()
                }
                .padding(.vertical, theme.spacing.xl)
            } else if viewModel.shippingRates.isEmpty {
                VStack(spacing: theme.spacing.md) {
                    Image(systemName: "shippingbox")
                        .font(.outfit(size: 36))
                        .foregroundColor(theme.colors.textSecondary.opacity(0.5))
                    Text("No shipping options available")
                        .font(.outfit(size: theme.typography.md, weight: .medium))
                        .foregroundColor(theme.colors.textSecondary)
                    Button("Try again") {
                        Task {
                            await viewModel.loadShippingRates(sellerPostalCode: nil)
                        }
                    }
                    .foregroundColor(theme.colors.primary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, theme.spacing.xl)
            } else {
                ForEach(viewModel.shippingRates) { rate in
                    ShippingRateRow(
                        rate: rate,
                        isSelected: viewModel.selectedRate?.id == rate.id,
                        theme: theme
                    ) {
                        viewModel.selectedRate = rate
                    }
                }
            }

            if viewModel.selectedRate != nil {
                Button {
                    viewModel.proceedToReview()
                } label: {
                    Text("Continue")
                        .font(.outfit(size: theme.typography.md, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(theme.colors.primary)
                        .cornerRadius(theme.borderRadius.md)
                }
            }
        }
    }

    // MARK: - Step 3: Review

    @ViewBuilder
    private func reviewStep(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {
            Text("Review Order")
                .font(.outfit(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)

            OrderSummaryView(
                listing: listing,
                shippingRate: viewModel.selectedRate,
                itemPrice: viewModel.formattedItemPrice,
                shippingPrice: viewModel.formattedShippingPrice,
                totalPrice: viewModel.formattedTotalPrice,
                theme: theme
            )

            // Shipping address summary
            VStack(alignment: .leading, spacing: theme.spacing.sm) {
                Text("Ship to")
                    .font(.outfit(size: theme.typography.sm, weight: .semibold))
                    .foregroundColor(theme.colors.text)

                let addr = viewModel.shippingAddress
                Group {
                    Text(addr.line1)
                    if !addr.line2.isEmpty { Text(addr.line2) }
                    Text("\(addr.city), \(addr.postalCode)")
                    Text(addr.country)
                }
                .font(.outfit(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
            }
            .padding(theme.spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.colors.surface)
            .cornerRadius(theme.borderRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .stroke(theme.colors.border, lineWidth: 1)
            )

            // Secure payment notice
            HStack(spacing: theme.spacing.xs) {
                Image(systemName: "lock.fill")
                    .font(.outfit(size: theme.typography.xs))
                Text("Secure payment powered by Stripe")
                    .font(.outfit(size: theme.typography.xs))
            }
            .foregroundColor(theme.colors.textSecondary)
            .frame(maxWidth: .infinity, alignment: .center)

            // Pay button
            if let paymentSheet = viewModel.paymentSheet {
                PaymentSheet.PaymentButton(
                    paymentSheet: paymentSheet,
                    onCompletion: { result in
                        guard let user = authVM.user else { return }
                        Task {
                            await viewModel.onPaymentComplete(result: result, customer: user)
                        }
                    }
                ) {
                    HStack {
                        Image(systemName: "creditcard.fill")
                        Text("Pay ") + Text(viewModel.formattedTotalPrice).font(.outfit(size: theme.typography.md, weight: .bold))
                    }
                    .font(.outfit(size: theme.typography.md, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(theme.colors.primary)
                    .cornerRadius(theme.borderRadius.md)
                }
            } else {
                Button {
                    guard let user = authVM.user else { return }
                    Task {
                        await viewModel.preparePaymentSheet(customer: user)
                    }
                } label: {
                    HStack {
                        if viewModel.isProcessing {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "creditcard.fill")
                        }
                        Text("Pay ") + Text(viewModel.formattedTotalPrice).font(.outfit(size: theme.typography.md, weight: .bold))
                    }
                    .font(.outfit(size: theme.typography.md, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(theme.colors.primary)
                    .cornerRadius(theme.borderRadius.md)
                }
                .disabled(viewModel.isProcessing)
            }
        }
    }

    // MARK: - Step 4: Payment (handled by PaymentSheet overlay)

    @ViewBuilder
    private func paymentStep(theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.lg) {
            ProgressView()
            Text("Processing payment...")
                .font(.outfit(size: theme.typography.md))
                .foregroundColor(theme.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, theme.spacing.xl)
    }

    // MARK: - Step 5: Confirmation

    @ViewBuilder
    private func confirmationStep(theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.lg) {
            Image(systemName: "checkmark.circle.fill")
                .font(.outfit(size: 64))
                .foregroundColor(theme.colors.success)

            Text("Purchase Complete!")
                .font(.outfit(size: theme.typography.xl, weight: .bold))
                .foregroundColor(theme.colors.text)

            Text("Your order has been placed successfully.")
                .font(.outfit(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)
                .multilineTextAlignment(.center)

            OrderSummaryView(
                listing: listing,
                shippingRate: viewModel.selectedRate,
                itemPrice: viewModel.formattedItemPrice,
                shippingPrice: viewModel.formattedShippingPrice,
                totalPrice: viewModel.formattedTotalPrice,
                theme: theme
            )

            // Go to Inbox
            Button {
                dismiss()
                let hasHome = marketplaceVM.isFeatureEnabled("homepage")
                navigationCoordinator.navigateToInbox(
                    transactionId: viewModel.createdTransactionId
                )
                // Adjust tab index based on whether home tab exists
                navigationCoordinator.selectedTab = hasHome ? 3 : 2
            } label: {
                HStack {
                    Image(systemName: "envelope.fill")
                    Text("Go to Inbox")
                }
                .font(.outfit(size: theme.typography.md, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(theme.colors.primary)
                .cornerRadius(theme.borderRadius.md)
            }

            // Continue Shopping
            Button {
                dismiss()
            } label: {
                Text("Continue Shopping")
                    .font(.outfit(size: theme.typography.md, weight: .medium))
                    .foregroundColor(theme.colors.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(theme.colors.primary.opacity(0.1))
                    .cornerRadius(theme.borderRadius.md)
            }
        }
        .padding(.vertical, theme.spacing.lg)
    }

    // MARK: - Helpers

    @ViewBuilder
    private func addressField(
        _ label: String,
        text: Binding<String>,
        required: Bool,
        placeholder: String,
        theme: AppTheme
    ) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            HStack(spacing: 2) {
                Text(label)
                    .font(.outfit(size: theme.typography.sm, weight: .semibold))
                    .foregroundColor(theme.colors.text)
                if required {
                    Text("*")
                        .foregroundColor(theme.colors.error)
                }
            }
            TextField(placeholder, text: text)
                .font(.outfit(size: theme.typography.md))
                .padding(theme.spacing.md)
                .background(theme.colors.surface)
                .cornerRadius(theme.borderRadius.md)
                .overlay(
                    RoundedRectangle(cornerRadius: theme.borderRadius.md)
                        .stroke(theme.colors.border, lineWidth: 1)
                )
        }
    }

    @ViewBuilder
    private func errorBanner(_ message: String, theme: AppTheme) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(theme.colors.error)
            Text(message)
                .font(.outfit(size: theme.typography.sm))
                .foregroundColor(theme.colors.error)
        }
        .padding(theme.spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.colors.error.opacity(0.1))
        .cornerRadius(theme.borderRadius.md)
    }
}
