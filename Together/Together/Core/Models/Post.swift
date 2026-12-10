import Foundation

enum Reaction: String, Codable, Sendable {
    case like
    case dislike
}

struct Post: Identifiable, Codable, Hashable, Sendable {
    typealias ID = String

    let id: ID
    let authorID: User.ID
    var authorUsername: String
    var authorAvatarURL: URL?
    var authorAccountType: AccountType
    let text: String
    let imageURL: URL?
    let createdAt: Date
    var likedBy: Set<User.ID>
    var dislikedBy: Set<User.ID>

    var likeCount: Int { likedBy.count }
    var dislikeCount: Int { dislikedBy.count }

    func reaction(of userID: User.ID) -> Reaction? {
        if likedBy.contains(userID) { return .like }
        if dislikedBy.contains(userID) { return .dislike }
        return nil
    }

    /// Returns a copy with the user's reaction replaced. Passing `nil` clears it.
    func applying(_ reaction: Reaction?, by userID: User.ID) -> Post {
        var copy = self
        copy.likedBy.remove(userID)
        copy.dislikedBy.remove(userID)
        switch reaction {
        case .like: copy.likedBy.insert(userID)
        case .dislike: copy.dislikedBy.insert(userID)
        case nil: break
        }
        return copy
    }

    /// Tapping the active reaction removes it; tapping the other one switches to it.
    func toggledReaction(_ reaction: Reaction, by userID: User.ID) -> Reaction? {
        self.reaction(of: userID) == reaction ? nil : reaction
    }
}

/// A post can be text only, a photo only, or both (FR3–FR5).
struct PostDraft: Sendable {
    static let maximumTextLength = 2_000

    var text: String
    var imageData: Data?

    var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isPostable: Bool {
        (!trimmedText.isEmpty || imageData != nil) && trimmedText.count <= Self.maximumTextLength
    }
}

struct PostCursor: Hashable, Sendable {
    let createdAt: Date
    let id: Post.ID

    init(post: Post) {
        createdAt = post.createdAt
        id = post.id
    }
}

struct PostPage: Sendable {
    let posts: [Post]
    let nextCursor: PostCursor?
}

extension Post {
    /// Newest first, with the identifier as a stable tie-breaker for paging.
    static func feedOrder(_ lhs: Post, _ rhs: Post) -> Bool {
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
        return lhs.id > rhs.id
    }

    func isOrdered(after cursor: PostCursor) -> Bool {
        if createdAt != cursor.createdAt { return createdAt < cursor.createdAt }
        return id < cursor.id
    }
}
