import Observation

@MainActor
@Observable
final class ProfileViewModel {
    private(set) var user: User?
    private(set) var posts: [Post] = []
    private(set) var phase: LoadPhase = .idle
    private(set) var isStartingConversation = false
    var errorMessage: String?

    let userID: User.ID
    let currentUserID: User.ID
    private let users: any UserRepository
    private let postRepository: any PostRepository
    private let messaging: any MessagingService

    init(
        userID: User.ID,
        currentUserID: User.ID,
        users: any UserRepository,
        posts: any PostRepository,
        messaging: any MessagingService
    ) {
        self.userID = userID
        self.currentUserID = currentUserID
        self.users = users
        self.postRepository = posts
        self.messaging = messaging
    }

    var isOwnProfile: Bool { userID == currentUserID }

    func load() async {
        if phase != .loaded { phase = .loading }
        do {
            async let user = users.user(withID: userID)
            async let posts = postRepository.posts(by: userID)
            self.user = try await user
            self.posts = try await posts
            phase = .loaded
        } catch {
            phase = .failed(error.userMessage)
        }
    }

    /// Reflects edits made elsewhere (for example in Edit Profile) without a reload.
    func apply(_ updatedUser: User) {
        guard updatedUser.id == userID else { return }
        user = updatedUser
        posts = posts.map { post in
            var post = post
            post.authorUsername = updatedUser.username
            post.authorAvatarURL = updatedUser.avatarURL
            return post
        }
    }

    func toggle(_ reaction: Reaction, on post: Post) async {
        let newReaction = post.toggledReaction(reaction, by: currentUserID)
        posts.replace(post.applying(newReaction, by: currentUserID))
        do {
            posts.replace(try await postRepository.setReaction(newReaction, on: post.id, by: currentUserID))
        } catch {
            posts.replace(post)
            errorMessage = error.userMessage
        }
    }

    func delete(_ post: Post) async {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        posts.remove(at: index)
        do {
            try await postRepository.deletePost(withID: post.id, requestedBy: currentUserID)
        } catch {
            posts.insert(post, at: min(index, posts.count))
            errorMessage = error.userMessage
        }
    }

    func startConversation() async -> Conversation? {
        guard !isOwnProfile else { return nil }
        isStartingConversation = true
        defer { isStartingConversation = false }
        do {
            return try await messaging.startConversation(from: currentUserID, with: userID)
        } catch {
            errorMessage = error.userMessage
            return nil
        }
    }
}
