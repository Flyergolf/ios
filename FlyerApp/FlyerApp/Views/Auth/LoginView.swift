import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @State private var email = ""
    @State private var password = ""
    @FocusState private var focusedField: Field?

    enum Field {
        case email, password
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        ZStack {
            theme.colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: theme.spacing.lg) {
                    Spacer().frame(height: 60)

                    // Logo / Title
                    VStack(spacing: theme.spacing.sm) {
                        Image(systemName: "cart.fill")
                            .font(.system(size: 48))
                            .foregroundColor(theme.colors.primary)

                        Text("Welcome Back")
                            .font(.system(size: theme.typography.xxl, weight: .bold))
                            .foregroundColor(theme.colors.text)

                        Text("Sign in to your account")
                            .font(.system(size: theme.typography.md))
                            .foregroundColor(theme.colors.textSecondary)
                    }

                    Spacer().frame(height: theme.spacing.lg)

                    // Form
                    VStack(spacing: theme.spacing.md) {
                        // Email field
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Email")
                                .font(.system(size: theme.typography.sm, weight: .medium))
                                .foregroundColor(theme.colors.textSecondary)

                            TextField("Enter your email", text: $email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                                .focused($focusedField, equals: .email)
                                .padding(12)
                                .background(theme.colors.surface)
                                .cornerRadius(theme.borderRadius.md)
                                .overlay(
                                    RoundedRectangle(cornerRadius: theme.borderRadius.md)
                                        .stroke(theme.colors.border, lineWidth: 1)
                                )
                        }

                        // Password field
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Password")
                                .font(.system(size: theme.typography.sm, weight: .medium))
                                .foregroundColor(theme.colors.textSecondary)

                            SecureField("Enter your password", text: $password)
                                .textContentType(.password)
                                .focused($focusedField, equals: .password)
                                .padding(12)
                                .background(theme.colors.surface)
                                .cornerRadius(theme.borderRadius.md)
                                .overlay(
                                    RoundedRectangle(cornerRadius: theme.borderRadius.md)
                                        .stroke(theme.colors.border, lineWidth: 1)
                                )
                        }
                    }

                    // Error
                    if let error = authVM.error {
                        Text(error)
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(theme.colors.error)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // Sign In button
                    Button {
                        focusedField = nil
                        Task {
                            await authVM.login(email: email, password: password)
                        }
                    } label: {
                        HStack {
                            if authVM.isLoading {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text("Sign In")
                                .font(.system(size: theme.typography.md, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(canSubmit ? theme.colors.primary : theme.colors.primary.opacity(0.5))
                        .foregroundColor(.white)
                        .cornerRadius(theme.borderRadius.lg)
                    }
                    .disabled(!canSubmit || authVM.isLoading)

                    // Forgot password
                    Button("Forgot Password?") {}
                        .font(.system(size: theme.typography.sm))
                        .foregroundColor(theme.colors.primary)

                    Spacer()

                    // Sign up
                    HStack(spacing: 4) {
                        Text("Don't have an account?")
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(theme.colors.textSecondary)
                        Button("Sign Up") {}
                            .font(.system(size: theme.typography.sm, weight: .semibold))
                            .foregroundColor(theme.colors.primary)
                    }
                    .padding(.bottom, theme.spacing.lg)
                }
                .padding(.horizontal, theme.spacing.lg)
            }
        }
        .onSubmit {
            switch focusedField {
            case .email:
                focusedField = .password
            case .password:
                if canSubmit {
                    Task { await authVM.login(email: email, password: password) }
                }
            case .none:
                break
            }
        }
        .sheet(isPresented: $authVM.needsPasswordSetup) {
            SetPasswordView()
                .environmentObject(authVM)
                .environmentObject(themeManager)
        }
    }

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty &&
        !password.isEmpty
    }
}
