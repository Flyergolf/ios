import SwiftUI

struct SetPasswordView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss

    @State private var password = ""
    @State private var confirmPassword = ""
    @FocusState private var focusedField: Field?

    enum Field {
        case password, confirmPassword
    }

    private var validationError: String? {
        if !password.isEmpty && password.count < 6 {
            return "Password must be at least 6 characters"
        }
        if !confirmPassword.isEmpty && password != confirmPassword {
            return "Passwords do not match"
        }
        return nil
    }

    private var canSubmit: Bool {
        password.count >= 6 && password == confirmPassword
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        NavigationStack {
            ZStack {
                theme.colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: theme.spacing.lg) {
                        Spacer().frame(height: theme.spacing.lg)

                        // Header
                        VStack(spacing: theme.spacing.sm) {
                            Image(systemName: "lock.shield")
                                .font(.system(size: 48))
                                .foregroundColor(theme.colors.primary)

                            Text("Set Your Password")
                                .font(.system(size: theme.typography.xxl, weight: .bold))
                                .foregroundColor(theme.colors.text)

                            Text("Your account doesn't have a password yet. Please create one to continue.")
                                .font(.system(size: theme.typography.sm))
                                .foregroundColor(theme.colors.textSecondary)
                                .multilineTextAlignment(.center)
                        }

                        Spacer().frame(height: theme.spacing.md)

                        // Form
                        VStack(spacing: theme.spacing.md) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("New Password")
                                    .font(.system(size: theme.typography.sm, weight: .medium))
                                    .foregroundColor(theme.colors.textSecondary)

                                SecureField("Enter a password", text: $password)
                                    .textContentType(.newPassword)
                                    .focused($focusedField, equals: .password)
                                    .padding(12)
                                    .background(theme.colors.surface)
                                    .cornerRadius(theme.borderRadius.md)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: theme.borderRadius.md)
                                            .stroke(theme.colors.border, lineWidth: 1)
                                    )
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Confirm Password")
                                    .font(.system(size: theme.typography.sm, weight: .medium))
                                    .foregroundColor(theme.colors.textSecondary)

                                SecureField("Confirm your password", text: $confirmPassword)
                                    .textContentType(.newPassword)
                                    .focused($focusedField, equals: .confirmPassword)
                                    .padding(12)
                                    .background(theme.colors.surface)
                                    .cornerRadius(theme.borderRadius.md)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: theme.borderRadius.md)
                                            .stroke(theme.colors.border, lineWidth: 1)
                                    )
                            }
                        }

                        // Validation error
                        if let validationError = validationError {
                            Text(validationError)
                                .font(.system(size: theme.typography.sm))
                                .foregroundColor(theme.colors.error)
                        }

                        // API error
                        if let error = authVM.error {
                            Text(error)
                                .font(.system(size: theme.typography.sm))
                                .foregroundColor(theme.colors.error)
                                .multilineTextAlignment(.center)
                        }

                        // Submit button
                        Button {
                            focusedField = nil
                            Task {
                                await authVM.setPassword(password: password, confirmPassword: confirmPassword)
                            }
                        } label: {
                            HStack {
                                if authVM.isLoading {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text("Set Password")
                                    .font(.system(size: theme.typography.md, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(canSubmit ? theme.colors.primary : theme.colors.primary.opacity(0.5))
                            .foregroundColor(.white)
                            .cornerRadius(theme.borderRadius.lg)
                        }
                        .disabled(!canSubmit || authVM.isLoading)
                    }
                    .padding(.horizontal, theme.spacing.lg)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        authVM.needsPasswordSetup = false
                        authVM.passwordSetupEmail = nil
                        authVM.error = nil
                        dismiss()
                    }
                    .foregroundColor(theme.colors.textSecondary)
                }
            }
        }
        .onChange(of: authVM.isAuthenticated) { isAuth in
            if isAuth { dismiss() }
        }
        .onSubmit {
            switch focusedField {
            case .password:
                focusedField = .confirmPassword
            case .confirmPassword:
                if canSubmit {
                    Task { await authVM.setPassword(password: password, confirmPassword: confirmPassword) }
                }
            case .none:
                break
            }
        }
    }
}
