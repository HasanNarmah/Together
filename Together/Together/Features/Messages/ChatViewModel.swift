import Observation

@MainActor
@Observable
final class ChatViewModel {
    private(set) var messages: [Message] = []
    private(set) var otherParticipant: User?
    private(set) var isSending = false
    var draft = ""
    var errorMessage: String?

    let conversation: Conversation
    let currentUserID: User.ID
    private let messaging: any MessagingService
    private let users: any UserRepository

    init(
        conversation: Conversation,
        currentUserID: User.ID,
        messaging: any MessagingService,
        users: any UserRepository
    ) {
        self.conversation = conversation
        self.currentUserID = currentUserID
        self.messaging = messaging
        self.users = users
    }

    var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    func loadParticipant() async {
        guard otherParticipant == nil,
              let otherID = conversation.otherParticipantID(for: currentUserID) else { return }
        otherParticipant = try? await users.user(withID: otherID)
    }

    func observeMessages() async {
        do {
            for try await messages in messaging.messages(in: conversation.id) {
                self.messages = messages
            }
        } catch {
            errorMessage = error.userMessage
        }
    }

    func send() async {
        guard canSend else { return }
        let text = draft
        draft = ""
        isSending = true
        defer { isSending = false }

        do {
            try await messaging.sendMessage(text, in: conversation.id, from: currentUserID)
        } catch {
            draft = text
            errorMessage = error.userMessage
        }
    }
}
