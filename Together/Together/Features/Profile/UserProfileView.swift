import SwiftUI

/// Another user's profile, opened from search.
struct UserProfileView: View {
    let userID: User.ID
    let currentUserID: User.ID

    @Environment(\.dependencies) private var dependencies
    @State private var viewModel: ProfileViewModel?
    @State private var activeConversation: Conversation?

    var body: some View {
        Group {
            if let viewModel {
                @Bindable var viewModel = viewModel
                ProfileContentView(viewModel: viewModel)
                    .errorAlert($viewModel.errorMessage)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            if viewModel.isStartingConversation {
                                ProgressView()
                            } else {
                                Button("Message", systemImage: "bubble.left.and.bubble.right") {
                                    Task { activeConversation = await viewModel.startConversation() }
                                }
                                .disabled(viewModel.user == nil)
                            }
                        }
                    }
            } else {
                ProgressView()
            }
        }
        .navigationTitle(viewModel?.user?.username ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $activeConversation) { conversation in
            ChatView(conversation: conversation, currentUserID: currentUserID)
        }
        .task {
            if viewModel == nil {
                viewModel = ProfileViewModel(
                    userID: userID,
                    currentUserID: currentUserID,
                    users: dependencies.users,
                    posts: dependencies.posts,
                    messaging: dependencies.messaging
                )
            }
            await viewModel?.load()
        }
    }
}

#Preview {
    NavigationStack {
        UserProfileView(userID: "olena", currentUserID: SampleData.previewUser.id)
    }
}
