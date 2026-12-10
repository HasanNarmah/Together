import SwiftUI

/// The signed-in user's own profile (FR10) with account management (FR11).
struct ProfileView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(SessionStore.self) private var session
    @State private var viewModel: ProfileViewModel?
    @State private var activeSheet: Sheet?
    @State private var isConfirmingSignOut = false
    @State private var errorMessage: String?

    private enum Sheet: Identifiable {
        case editProfile
        case privacy

        var id: Self { self }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    @Bindable var viewModel = viewModel
                    ProfileContentView(viewModel: viewModel)
                        .errorAlert($viewModel.errorMessage)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Together")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    menu
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .editProfile:
                    EditProfileView()
                case .privacy:
                    PrivacySettingsView()
                }
            }
            .confirmationDialog("Sign out of Together?", isPresented: $isConfirmingSignOut, titleVisibility: .visible) {
                Button("Sign Out", role: .destructive, action: signOut)
            }
            .errorAlert($errorMessage)
        }
        .task {
            guard viewModel == nil, let user = session.currentUser else { return }
            let viewModel = ProfileViewModel(
                userID: user.id,
                currentUserID: user.id,
                users: dependencies.users,
                posts: dependencies.posts,
                messaging: dependencies.messaging
            )
            self.viewModel = viewModel
            await viewModel.load()
        }
        .onChange(of: session.currentUser) { _, user in
            if let user {
                viewModel?.apply(user)
            }
        }
    }

    private var menu: some View {
        Menu {
            Button("Edit Profile", systemImage: "pencil") { activeSheet = .editProfile }
            Button("Privacy & Data", systemImage: "hand.raised") { activeSheet = .privacy }
            Divider()
            Button("Sign Out", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                isConfirmingSignOut = true
            }
        } label: {
            Image(systemName: "ellipsis")
                .rotationEffect(.degrees(90))
        }
        .accessibilityLabel("Profile options")
    }

    private func signOut() {
        Task {
            do {
                try await session.signOut()
            } catch {
                errorMessage = error.userMessage
            }
        }
    }
}

#Preview {
    ProfileView()
        .environment(SessionStore.preview())
}
