import SwiftUI

struct InlineLoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    @State private var email = ""
    @State private var password = ""
    @FocusState private var focusedField: Field?

    let icon: String
    let title: String
    let subtitle: String

    enum Field {
        case email, password
    }

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        ScrollView {
            VStack(spacing: theme.spacing.lg) {
                Spacer().frame(height: 40)

                // Icon + Message
                VStack(spacing: theme.spacing.sm) {
                    Image(systemName: icon)
                        .font(.system(size: 48))
                        .foregroundColor(theme.colors.textSecondary.opacity(0.5))

                    Text(title)
                        .font(.system(size: theme.typography.xl, weight: .bold))
                        .foregroundColor(theme.colors.text)

                    Text(subtitle)
                        .font(.system(size: theme.typography.md))
                        .foregroundColor(theme.colors.textSecondary)
                        .multilineTextAlignment(.center)
                }

                Spacer().frame(height: theme.spacing.sm)

                // Login Form
                VStack(spacing: theme.spacing.md) {
                    TextField("Email", text: $email)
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

                    SecureField("Password", text: $password)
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

                if let error = authVM.error {
                    Text(error)
                        .font(.system(size: theme.typography.sm))
                        .foregroundColor(theme.colors.error)
                        .multilineTextAlignment(.center)
                }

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

                HStack(spacing: 4) {
                    Text("Don't have an account?")
                        .font(.system(size: theme.typography.sm))
                        .foregroundColor(theme.colors.textSecondary)
                    Button("Sign Up") {}
                        .font(.system(size: theme.typography.sm, weight: .semibold))
                        .foregroundColor(theme.colors.primary)
                }
            }
            .padding(.horizontal, theme.spacing.lg)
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
        !email.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
    }
}
