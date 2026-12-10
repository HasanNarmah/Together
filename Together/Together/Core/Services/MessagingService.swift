import Foundation

/// Direct messages between users (FR12, FR13).
///
/// The stream-based API maps directly onto real-time backends such as Firestore
/// snapshot listeners or a WebSocket connection.
protocol MessagingService: Sendable {
    func conversations(for userID: User.ID) -> AsyncThrowingStream<[Conversation], Error>
    func messages(in conversationID: Conversation.ID) -> AsyncThrowingStream<[Message], Error>
    /// Returns the existing conversation between the two users, or creates one.
    func startConversation(from userID: User.ID, with otherUserID: User.ID) async throws -> Conversation
    func sendMessage(_ text: String, in conversationID: Conversation.ID, from senderID: User.ID) async throws
}
