import SwiftUI

struct ChatView: View {
    let conversation: Conversation
    let currentUserID: User.ID

    @Environment(\.dependencies) private var dependencies
    @State private var viewModel: ChatViewModel?
    @FocusState private var isInputFocused: Bool

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(viewModel?.otherParticipant?.username ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .task {
            if viewModel == nil {
                viewModel = ChatViewModel(
                    conversation: conversation,
                    currentUserID: currentUserID,
                    messaging: dependencies.messaging,
                    users: dependencies.users
                )
            }
        }
    }

    private func content(_ viewModel: ChatViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(viewModel.messages) { message in
                        MessageBubble(message: message, isFromCurrentUser: message.senderID == currentUserID)
                            .id(message.id)
                    }
                }
                .padding()
            }
            .defaultScrollAnchor(.bottom)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.messages.last?.id) { _, lastID in
                guard let lastID else { return }
                withAnimation { proxy.scrollTo(lastID, anchor: .bottom) }
            }
            .overlay {
                if viewModel.messages.isEmpty {
                    ContentUnavailableView(
                        "Say hello",
                        systemImage: "hand.wave",
                        description: Text("Messages are only visible to you and the person you're talking to.")
                    )
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Message", text: $viewModel.draft, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($isInputFocused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20))

                Button {
                    Task { await viewModel.send() }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                }
                .disabled(!viewModel.canSend)
                .accessibilityLabel("Send")
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
        .errorAlert($viewModel.errorMessage)
        .task { await viewModel.loadParticipant() }
        .task { await viewModel.observeMessages() }
    }
}

private struct MessageBubble: View {
    let message: Message
    let isFromCurrentUser: Bool

    var body: some View {
        HStack {
            if isFromCurrentUser { Spacer(minLength: 48) }
            VStack(alignment: isFromCurrentUser ? .trailing : .leading, spacing: 2) {
                Text(message.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .foregroundStyle(isFromCurrentUser ? .white : .primary)
                    .background(
                        isFromCurrentUser ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color(.secondarySystemBackground)),
                        in: .rect(cornerRadius: 18)
                    )
                Text(message.sentAt, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if !isFromCurrentUser { Spacer(minLength: 48) }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        ChatView(
            conversation: Conversation(
                id: "c1", participantIDs: ["demo", "reunite"], lastMessagePreview: nil,
                lastMessageSenderID: nil, updatedAt: .now
            ),
            currentUserID: "demo"
        )
    }
}
