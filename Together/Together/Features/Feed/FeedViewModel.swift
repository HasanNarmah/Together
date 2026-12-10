import Observation

@MainActor
@Observable
final class FeedViewModel {
    private(set) var posts: [Post] = []
    private(set) var phase: LoadPhase = .idle
    private(set) var isLoadingMore = false
    var errorMessage: String?

    let currentUserID: User.ID
    private let repository: any PostRepository
    private let pageSize: Int
    private var nextCursor: PostCursor?

    init(repository: any PostRepository, currentUserID: User.ID, pageSize: Int = 20) {
        self.repository = repository
        self.currentUserID = currentUserID
        self.pageSize = pageSize
    }

    var hasMore: Bool { nextCursor != nil }

    func loadIfNeeded() async {
        guard phase == .idle else { return }
        phase = .loading
        await refresh()
    }

    func refresh() async {
        do {
            let page = try await repository.feed(after: nil, limit: pageSize)
            posts = page.posts
            nextCursor = page.nextCursor
            phase = .loaded
        } catch {
            if posts.isEmpty {
                phase = .failed(error.userMessage)
            } else {
                errorMessage = error.userMessage
            }
        }
    }

    /// Fetches the next page when the given post is near the end of the list.
    func loadMoreIfNeeded(after post: Post) async {
        guard let cursor = nextCursor, !isLoadingMore,
              let index = posts.firstIndex(where: { $0.id == post.id }),
              index >= posts.count - 5 else { return }

        isLoadingMore = true
        defer { isLoadingMore = false }
        do {
            let page = try await repository.feed(after: cursor, limit: pageSize)
            let knownIDs = Set(posts.map(\.id))
            posts.append(contentsOf: page.posts.filter { !knownIDs.contains($0.id) })
            nextCursor = page.nextCursor
        } catch {
            errorMessage = error.userMessage
        }
    }

    func didCreate(_ post: Post) {
        posts.insert(post, at: 0)
    }

    func toggle(_ reaction: Reaction, on post: Post) async {
        let newReaction = post.toggledReaction(reaction, by: currentUserID)
        posts.replace(post.applying(newReaction, by: currentUserID))

        do {
            let saved = try await repository.setReaction(newReaction, on: post.id, by: currentUserID)
            posts.replace(saved)
        } catch {
            posts.replace(post)
            errorMessage = error.userMessage
        }
    }

    func delete(_ post: Post) async {
        guard post.authorID == currentUserID,
              let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        posts.remove(at: index)

        do {
            try await repository.deletePost(withID: post.id, requestedBy: currentUserID)
        } catch {
            posts.insert(post, at: min(index, posts.count))
            errorMessage = error.userMessage
        }
    }
}
