import Foundation

struct MockMessagingService: MessagingService {
    let backend: MockBackend
    var latency: SimulatedLatency = .realistic
    /// When enabled, the other participant answers after a short delay so the
    /// real-time behaviour can be tried out without a second device.
    var simulatesReplies = false

    func conversations(for userID: User.ID) -> AsyncThrowingStream<[Conversation], Error> {
        backend.observe { state in
            state.conversations.values
                .filter { $0.participantIDs.contains(userID) && $0.lastMessagePreview != nil }
                .sorted { $0.updatedAt > $1.updatedAt }
        }
    }

    func messages(in conversationID: Conversation.ID) -> AsyncThrowingStream<[Message], Error> {
        backend.observe { state in
            (state.messages[conversationID] ?? []).sorted { $0.sentAt < $1.sentAt }
        }
    }

    func startConversation(from userID: User.ID, with otherUserID: User.ID) async throws -> Conversation {
        guard userID != otherUserID else { throw AppError.notPermitted }
        try await latency.wait()

        return try await backend.write { state in
            let participants = Set([userID, otherUserID])
            if let existing = state.conversations.values.first(where: { Set($0.participantIDs) == participants }) {
                return existing
            }

            let recipient = try state.requireUser(otherUserID)
            guard recipient.privacy.allowsMessagesFromAnyone else {
                throw AppError.recipientNotAcceptingMessages
            }
            _ = try state.requireUser(userID)

            let conversation = Conversation(
                id: UUID().uuidString,
                participantIDs: [userID, otherUserID],
                lastMessagePreview: nil,
                lastMessageSenderID: nil,
                updatedAt: .now
            )
            state.conversations[conversation.id] = conversation
            return conversation
        }
    }

    func sendMessage(_ text: String, in conversationID: Conversation.ID, from senderID: User.ID) async throws {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw AppError.emptyMessage }
        guard text.count <= Message.maximumLength else { throw AppError.messageTooLong }
        try await latency.wait()

        let conversation = try await backend.write { state in
            try Self.append(text, from: senderID, to: conversationID, in: &state)
        }

        if simulatesReplies, let replierID = conversation.otherParticipantID(for: senderID) {
            scheduleReply(from: replierID, in: conversationID)
        }
    }

    private func scheduleReply(from replierID: User.ID, in conversationID: Conversation.ID) {
        let backend = backend
        Task {
            try? await Task.sleep(for: .seconds(2))
            let reply = Self.cannedReplies.randomElement() ?? "Thank you."
            _ = try? await backend.write { state in
                try Self.append(reply, from: replierID, to: conversationID, in: &state)
            }
        }
    }

    @discardableResult
    private static func append(
        _ text: String,
        from senderID: User.ID,
        to conversationID: Conversation.ID,
        in state: inout MockBackend.State
    ) throws -> Conversation {
        guard var conversation = state.conversations[conversationID] else { throw AppError.notFound }
        guard conversation.participantIDs.contains(senderID) else { throw AppError.notPermitted }

        let message = Message(
            id: UUID().uuidString,
            conversationID: conversationID,
            senderID: senderID,
            text: text,
            sentAt: .now
        )
        state.messages[conversationID, default: []].append(message)
        conversation.lastMessagePreview = text
        conversation.lastMessageSenderID = senderID
        conversation.updatedAt = message.sentAt
        state.conversations[conversationID] = conversation
        return conversation
    }

    private static let cannedReplies = [
        "Thank you for reaching out. Are you somewhere safe right now?",
        "We have space at the community centre tonight if you need it.",
        "I'll share this with the group and get back to you.",
        "Glad to hear from you. Let's keep in touch here."
    ]
}
