import SwiftUI

struct SignInView: View {
    let onRegisterTapped: () -> Void

    @Environment(\.dependencies) private var dependencies
    @Environment(SessionStore.self) private var session
    @State private var viewModel: SignInViewModel?
    @State private var isShowingPasswordReset = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case email
        case password
    }

    var body: some View {
        Group {
            if let viewModel {
                form(viewModel)
            } else {
                // The task below only runs once this branch renders something.
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            if viewModel == nil {
                viewModel = SignInViewModel(auth: dependencies.auth)
            }
        }
        .sheet(isPresented: $isShowingPasswordReset) {
            PasswordResetView()
        }
    }

    private func form(_ viewModel: SignInViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Sign in")
                    .font(.largeTitle.bold())
                BrandMark()

                VStack(spacing: 12) {
                    TextField("Email", text: $viewModel.email)
                        .textContentType(.username)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .password }
                        .outlinedField()

                    SecureField("Password", text: $viewModel.password)
                        .textContentType(.password)
                        .focused($focusedField, equals: .password)
                        .submitLabel(.go)
                        .onSubmit(submit)
                        .outlinedField()
                }

                Button("Reset password?") { isShowingPasswordReset = true }
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                InlineErrorText(message: viewModel.errorMessage)

                Button("Sign in", action: submit)
                    .buttonStyle(.primary(isLoading: viewModel.isSubmitting))
                    .disabled(!viewModel.canSubmit)

                #if DEBUG
                DemoAccountHint {
                    viewModel.email = SampleData.demoEmail
                    viewModel.password = SampleData.demoPassword
                }
                #endif
            }
            .padding(24)
            .animation(.default, value: viewModel.errorMessage)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 4) {
                Text("Don't have an account?")
                    .foregroundStyle(.secondary)
                Button("Register Now", action: onRegisterTapped)
                    .fontWeight(.semibold)
            }
            .font(.footnote)
            .padding()
        }
    }

    private func submit() {
        guard let viewModel else { return }
        focusedField = nil
        Task {
            if let user = await viewModel.signIn() {
                session.didAuthenticate(as: user)
            }
        }
    }
}

#if DEBUG
/// Development-only shortcut for the mock backend's demo account.
private struct DemoAccountHint: View {
    let fill: () -> Void

    var body: some View {
        Button(action: fill) {
            Label("Use demo account", systemImage: "person.badge.key")
                .font(.footnote)
        }
        .frame(maxWidth: .infinity)
    }
}
#endif

#Preview {
    NavigationStack {
        SignInView(onRegisterTapped: {})
    }
    .environment(SessionStore.preview(signedInAs: nil))
}
