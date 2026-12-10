import PhotosUI
import SwiftUI

struct RegisterView: View {
    let onSignInTapped: () -> Void

    @Environment(\.dependencies) private var dependencies
    @Environment(SessionStore.self) private var session
    @State private var viewModel: RegisterViewModel?
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case username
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
                viewModel = RegisterViewModel(auth: dependencies.auth)
            }
        }
    }

    private func form(_ viewModel: RegisterViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Register")
                    .font(.largeTitle.bold())
                BrandMark()

                PhotosPicker(selection: $viewModel.avatarSelection, matching: .images) {
                    AvatarPreview(data: viewModel.avatarData)
                }
                .frame(maxWidth: .infinity)
                .accessibilityLabel("Choose profile photo")

                VStack(spacing: 12) {
                    TextField("Username", text: $viewModel.username)
                        .textContentType(.nickname)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .username)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .email }
                        .outlinedField()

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
                        .textContentType(.newPassword)
                        .focused($focusedField, equals: .password)
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                        .outlinedField()

                    Text("At least 8 characters, including a letter and a number.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                AccountTypePicker(selection: $viewModel.accountType)

                InlineErrorText(message: viewModel.errorMessage)

                Button("Sign Up", action: submit)
                    .buttonStyle(.primary(isLoading: viewModel.isSubmitting))
                    .disabled(!viewModel.canSubmit)
            }
            .padding(24)
            .animation(.default, value: viewModel.errorMessage)
        }
        .onChange(of: viewModel.avatarSelection) {
            Task { await viewModel.loadAvatar() }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 4) {
                Text("Already have an account?")
                    .foregroundStyle(.secondary)
                Button("Login Now", action: onSignInTapped)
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
            if let user = await viewModel.register() {
                session.didAuthenticate(as: user)
            }
        }
    }
}

private struct AvatarPreview: View {
    let data: Data?

    var body: some View {
        Group {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "person.crop.circle.badge.plus")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.secondary)
                    .padding(8)
            }
        }
        .frame(width: 96, height: 96)
        .clipShape(.circle)
    }
}

/// Registration offers two account types (FR1).
private struct AccountTypePicker: View {
    @Binding var selection: AccountType

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Account type")
                .font(.subheadline.weight(.semibold))
            Picker("Account type", selection: $selection) {
                ForEach(AccountType.allCases) { type in
                    Text(type.title).tag(type)
                }
            }
            .pickerStyle(.segmented)
            Text(selection.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        RegisterView(onSignInTapped: {})
    }
    .environment(SessionStore.preview(signedInAs: nil))
}
