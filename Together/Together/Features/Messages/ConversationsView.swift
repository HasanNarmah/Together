import SwiftUI

/// The list of direct-message threads (FR12, FR13), opened from the Events screen.
struct ConversationsView: View {
    let currentUserID: User.ID

    @Environment(\.dependencies) private var dependencies
    @State private var viewModel: ConversationsViewModel?
    @State private var isComposing = false
    @State private var newConversation: Conversation?

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel)
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Messages")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(for: Conversation.self) { conversation in
            ChatView(conversation: conversation, currentUserID: currentUserID)
        }
        .navigationDestination(item: $newConversation) { conversation in
            ChatView(conversation: conversation, currentUserID: currentUserID)
        }
        .task {
            if viewModel == nil {
                viewModel = ConversationsViewModel(
                    messaging: dependencies.messaging,
                    users: dependencies.users,
                    currentUserID: currentUserID
                )
            }
            await viewModel?.observe()
        }
    }

    private func content(_ viewModel: ConversationsViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return PhaseView(phase: viewModel.phase, retry: { await viewModel.observe() }) {
            List(viewModel.conversations) { conversation in
                NavigationLink(value: conversation) {
                    ConversationRow(
                        conversation: conversation,
                        participant: viewModel.otherParticipant(in: conversation),
                        currentUserID: currentUserID
                    )
                }
            }
            .listStyle(.plain)
            .overlay {
                if viewModel.conversations.isEmpty {
                    ContentUnavailableView(
                        "No messages yet",
                        systemImage: "bubble.left.and.bubble.right",
                        description: Text("Start a conversation with someone on Together.")
                    )
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                isComposing = true
            } label: {
                Label("New Message", systemImage: "plus")
            }
            .buttonStyle(.primary)
            .padding()
        }
        .sheet(isPresented: $isComposing) {
            NewMessageView(currentUserID: currentUserID) { user in
                isComposing = false
                Task { newConversation = await viewModel.startConversation(with: user) }
            }
        }
        .errorAlert($viewModel.errorMessage)
    }
}

private struct ConversationRow: View {
    let conversation: Conversation
    let participant: User?
    let currentUserID: User.ID

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(url: participant?.avatarURL, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(participant?.username ?? "Together user")
                    .font(.headline)
                Text(preview)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(conversation.updatedAt.shortElapsedDescription())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var preview: String {
        let text = conversation.lastMessagePreview ?? ""
        return conversation.lastMessageSenderID == currentUserID ? "You: \(text)" : text
    }
}

#Preview {
    NavigationStack {
        ConversationsView(currentUserID: SampleData.previewUser.id)
    }
}
