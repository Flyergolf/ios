import SwiftUI

struct AddressFormView: View {
    let addressType: AddressType

    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @StateObject private var viewModel: AddressViewModel

    init(type: AddressType) {
        self.addressType = type
        self._viewModel = StateObject(wrappedValue: AddressViewModel(type: type))
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        Group {
            if viewModel.isLoading {
                Color.clear.overlay(ProgressView()).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                formContent(theme: theme)
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(addressType.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Save") {
                    Task {
                        guard let userId = authVM.user?.id else { return }
                        await viewModel.saveAddress(userId: userId)
                    }
                }
                .font(.system(size: theme.typography.md, weight: .semibold))
                .foregroundColor(viewModel.isValid ? theme.colors.primary : theme.colors.textSecondary)
                .disabled(!viewModel.isValid || viewModel.isSaving)
            }
        }
        .task {
            if let userId = authVM.user?.id {
                await viewModel.loadAddress(userId: userId)
            }
        }
        .overlay {
            if viewModel.isSaving {
                Color.black.opacity(0.3).ignoresSafeArea()
                ProgressView("Saving...")
                    .padding(theme.spacing.lg)
                    .background(theme.colors.surface)
                    .cornerRadius(theme.borderRadius.lg)
            }
        }
    }

    @ViewBuilder
    private func formContent(theme: AppTheme) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.lg) {
                // Success
                if viewModel.didSave {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(theme.colors.success)
                        Text("Address saved")
                            .font(.system(size: theme.typography.sm, weight: .medium))
                            .foregroundColor(theme.colors.success)
                    }
                    .padding(theme.spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.colors.success.opacity(0.1))
                    .cornerRadius(theme.borderRadius.md)
                }

                // Error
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

                // Fields
                fieldSection("Address Line 1", required: true, theme: theme) {
                    TextField("Street address", text: $viewModel.line1)
                        .textFieldStyle(theme: theme)
                }

                fieldSection("Address Line 2", required: false, theme: theme) {
                    TextField("Flat, unit, etc.", text: $viewModel.line2)
                        .textFieldStyle(theme: theme)
                }

                fieldSection("City", required: true, theme: theme) {
                    TextField("City or town", text: $viewModel.city)
                        .textFieldStyle(theme: theme)
                }

                fieldSection("County / State", required: false, theme: theme) {
                    TextField("County or state", text: $viewModel.state)
                        .textFieldStyle(theme: theme)
                }

                fieldSection("Postal Code", required: true, theme: theme) {
                    TextField("Postal code", text: $viewModel.postalCode)
                        .textFieldStyle(theme: theme)
                }

                fieldSection("Country", required: true, theme: theme) {
                    TextField("Country", text: $viewModel.country)
                        .textFieldStyle(theme: theme)
                }
            }
            .padding(theme.spacing.lg)
        }
    }

    @ViewBuilder
    private func fieldSection(_ label: String, required: Bool, theme: AppTheme, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            HStack(spacing: 2) {
                Text(label)
                    .font(.system(size: theme.typography.sm, weight: .semibold))
                    .foregroundColor(theme.colors.text)
                if required {
                    Text("*")
                        .foregroundColor(theme.colors.error)
                }
            }
            content()
        }
    }
}

// MARK: - Themed TextField Style

private extension View {
    func textFieldStyle(theme: AppTheme) -> some View {
        self
            .font(.system(size: theme.typography.md))
            .padding(theme.spacing.md)
            .background(theme.colors.surface)
            .cornerRadius(theme.borderRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .stroke(theme.colors.border, lineWidth: 1)
            )
    }
}
