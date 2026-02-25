import SwiftUI
import StripePaymentSheet

struct PaymentDetailsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @StateObject private var viewModel = PaymentMethodsViewModel()

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        Group {
            if viewModel.isLoading {
                Color.clear.overlay(ProgressView()).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.paymentMethods.isEmpty {
                emptyState(theme: theme)
            } else {
                cardList(theme: theme)
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle("Payment Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if let paymentSheet = viewModel.paymentSheet {
                    PaymentSheet.PaymentButton(
                        paymentSheet: paymentSheet,
                        onCompletion: { result in
                            Task { await viewModel.onAddCardComplete(result: result) }
                        }
                    ) {
                        Text("Add")
                            .font(.system(size: theme.typography.md, weight: .semibold))
                            .foregroundColor(theme.colors.primary)
                    }
                } else {
                    Button("Add") {
                        Task { await viewModel.prepareAddCard() }
                    }
                    .font(.system(size: theme.typography.md, weight: .semibold))
                    .foregroundColor(theme.colors.primary)
                    .disabled(viewModel.isProcessing)
                }
            }
        }
        .task { await viewModel.loadPaymentMethods() }
        .alert("Remove Card", isPresented: $viewModel.showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                Task { await viewModel.deletePaymentMethod() }
            }
        } message: {
            if let method = viewModel.methodToDelete, let card = method.card {
                Text("Remove \(card.brand.capitalized) ending in \(card.last4)?")
            } else {
                Text("Are you sure you want to remove this card?")
            }
        }
        .overlay {
            if viewModel.isProcessing {
                Color.black.opacity(0.3).ignoresSafeArea()
                ProgressView()
                    .padding(theme.spacing.lg)
                    .background(theme.colors.surface)
                    .cornerRadius(theme.borderRadius.lg)
            }
        }
    }

    // MARK: - Empty State

    @ViewBuilder
    private func emptyState(theme: AppTheme) -> some View {
        VStack(spacing: theme.spacing.lg) {
            Spacer()

            Image(systemName: "creditcard")
                .font(.system(size: 48))
                .foregroundColor(theme.colors.textSecondary.opacity(0.5))

            Text("No saved cards")
                .font(.system(size: theme.typography.lg, weight: .semibold))
                .foregroundColor(theme.colors.text)

            Text("Add a card to speed up checkout")
                .font(.system(size: theme.typography.sm))
                .foregroundColor(theme.colors.textSecondary)

            if let paymentSheet = viewModel.paymentSheet {
                PaymentSheet.PaymentButton(
                    paymentSheet: paymentSheet,
                    onCompletion: { result in
                        Task { await viewModel.onAddCardComplete(result: result) }
                    }
                ) {
                    addCardButtonLabel(theme: theme)
                }
            } else {
                Button {
                    Task { await viewModel.prepareAddCard() }
                } label: {
                    addCardButtonLabel(theme: theme)
                }
                .disabled(viewModel.isProcessing)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(theme.spacing.lg)
    }

    @ViewBuilder
    private func addCardButtonLabel(theme: AppTheme) -> some View {
        HStack {
            Image(systemName: "plus")
            Text("Add Card")
        }
        .font(.system(size: theme.typography.md, weight: .semibold))
        .foregroundColor(.white)
        .padding(.horizontal, theme.spacing.xl)
        .padding(.vertical, 14)
        .background(theme.colors.primary)
        .cornerRadius(theme.borderRadius.md)
    }

    // MARK: - Card List

    @ViewBuilder
    private func cardList(theme: AppTheme) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.lg) {
                // Success banner
                if let success = viewModel.successMessage {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(theme.colors.success)
                        Text(success)
                            .font(.system(size: theme.typography.sm, weight: .medium))
                            .foregroundColor(theme.colors.success)
                    }
                    .padding(theme.spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.colors.success.opacity(0.1))
                    .cornerRadius(theme.borderRadius.md)
                }

                // Error banner
                if let error = viewModel.error {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(theme.colors.error)
                        Text(error)
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(theme.colors.error)
                    }
                    .padding(theme.spacing.md)
                    .background(theme.colors.error.opacity(0.1))
                    .cornerRadius(theme.borderRadius.md)
                }

                // Cards
                VStack(spacing: 0) {
                    ForEach(Array(viewModel.paymentMethods.enumerated()), id: \.element.id) { index, method in
                        cardRow(method: method, theme: theme)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                Task { await viewModel.setDefault(method) }
                            }

                        if index < viewModel.paymentMethods.count - 1 {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
                .background(theme.colors.surface)
                .cornerRadius(theme.borderRadius.lg)
            }
            .padding(theme.spacing.lg)
        }
    }

    // MARK: - Card Row

    @ViewBuilder
    private func cardRow(method: PaymentMethod, theme: AppTheme) -> some View {
        HStack(spacing: theme.spacing.md) {
            Image(systemName: "creditcard.fill")
                .font(.system(size: 20))
                .foregroundColor(theme.colors.primary)
                .frame(width: 32, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: theme.spacing.sm) {
                    Text("\(method.card?.brand.capitalized ?? "Card") ending in \(method.card?.last4 ?? "****")")
                        .font(.system(size: theme.typography.md, weight: .medium))
                        .foregroundColor(theme.colors.text)

                    if method.isDefault {
                        Text("DEFAULT")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(theme.colors.primary)
                            .cornerRadius(4)
                    }
                }

                if let card = method.card {
                    Text("Exp \(String(format: "%02d", card.expMonth))/\(String(card.expYear % 100))")
                        .font(.system(size: theme.typography.sm))
                        .foregroundColor(theme.colors.textSecondary)
                }
            }

            Spacer()

            Button {
                viewModel.confirmDelete(method)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 14))
                    .foregroundColor(theme.colors.error.opacity(0.7))
            }
        }
        .padding(.horizontal, theme.spacing.md)
        .padding(.vertical, 14)
    }
}
