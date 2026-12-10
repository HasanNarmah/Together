import Foundation

struct Conversation: Identifiable, Codable, Hashable, Sendable {
    typealias ID = String

    let id: ID
    let participantIDs: [User.ID]
    var lastMessagePreview: String?
    var lastMessageSenderID: User.ID?
    var updatedAt: Date

    func otherParticipantID(for userID: User.ID) -> User.ID? {
        participantIDs.first { $0 != userID }
    }
}

struct Message: Identifiable, Codable, Hashable, Sendable {
    typealias ID = String
    static let maximumLength = 2_000

    let id: ID
    let conversationID: Conversation.ID
    let senderID: User.ID
    let text: String
    let sentAt: Date
}
