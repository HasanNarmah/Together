import Foundation

/// The events feed (FR3–FR7).
protocol PostRepository: Sendable {
    /// Pages through the feed newest first. Pass the previous page's `nextCursor` to continue.
    func feed(after cursor: PostCursor?, limit: Int) async throws -> PostPage
    func posts(by authorID: User.ID) async throws -> [Post]
    func createPost(_ draft: PostDraft, by author: User) async throws -> Post
    func deletePost(withID postID: Post.ID, requestedBy userID: User.ID) async throws
    func setReaction(_ reaction: Reaction?, on postID: Post.ID, by userID: User.ID) async throws -> Post
}
