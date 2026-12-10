import Observation

@MainActor
@Observable
final class ConversationsViewModel {
    private(set) var conversations: [Conversation] = []
    private(set) var participants: [User.ID: User] = [:]
    private(set) var phase: LoadPhase = .idle
    var errorMessage: String?

    let currentUserID: User.ID
    private let messaging: any MessagingService
    private let users: any UserRepository

    init(messaging: any MessagingService, users: any UserRepository, currentUserID: User.ID) {
        self.messaging = messaging
        self.users = users
        self.currentUserID = currentUserID
    }

    func otherParticipant(in conversation: Conversation) -> User? {
        conversation.otherParticipantID(for: currentUserID).flatMap { participants[$0] }
    }

    /// Listens for conversation changes until the calling task is cancelled.
    func observe() async {
        if phase == .idle { phase = .loading }
        do {
            for try await conversations in messaging.conversations(for: currentUserID) {
                await resolveParticipants(for: conversations)
                self.conversations = conversations
                phase = .loaded
            }
        } catch {
            phase = .failed(error.userMessage)
        }
    }

    func startConversation(with user: User) async -> Conversation? {
        do {
            participants[user.id] = user
            return try await messaging.startConversation(from: currentUserID, with: user.id)
        } catch {
            errorMessage = error.userMessage
            return nil
        }
    }

    private func resolveParticipants(for conversations: [Conversation]) async {
        let missing = Set(conversations.compactMap { $0.otherParticipantID(for: currentUserID) })
            .subtracting(participants.keys)
        guard !missing.isEmpty else { return }
        if let fetched = try? await users.users(withIDs: Array(missing)) {
            for user in fetched {
                participants[user.id] = user
            }
        }
    }
}
