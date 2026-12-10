import Foundation

struct MockPostRepository: PostRepository {
    let backend: MockBackend
    let media: any MediaStorage
    var latency: SimulatedLatency = .realistic

    func feed(after cursor: PostCursor?, limit: Int) async throws -> PostPage {
        try await latency.wait()
        return await backend.read { state in
            let ordered = state.posts.values
                .filter { post in cursor.map(post.isOrdered(after:)) ?? true }
                .sorted(by: Post.feedOrder)
            let page = Array(ordered.prefix(limit))
            let hasMore = ordered.count > limit
            return PostPage(posts: page, nextCursor: hasMore ? page.last.map(PostCursor.init(post:)) : nil)
        }
    }

    func posts(by authorID: User.ID) async throws -> [Post] {
        try await latency.wait()
        return await backend.read { state in
            state.posts.values
                .filter { $0.authorID == authorID }
                .sorted(by: Post.feedOrder)
        }
    }

    func createPost(_ draft: PostDraft, by author: User) async throws -> Post {
        guard draft.trimmedText.count <= PostDraft.maximumTextLength else { throw AppError.postTooLong }
        guard draft.isPostable else { throw AppError.emptyPost }
        try await latency.wait()

        var imageURL: URL?
        if let imageData = draft.imageData {
            imageURL = try await media.uploadImage(imageData, to: .posts)
        }

        let text = draft.trimmedText
        let uploadedImageURL = imageURL
        let authorID = author.id
        do {
            return try await backend.write { state in
                let author = try state.requireUser(authorID)
                let post = Post(
                    id: UUID().uuidString,
                    authorID: author.id,
                    authorUsername: author.username,
                    authorAvatarURL: author.avatarURL,
                    authorAccountType: author.accountType,
                    text: text,
                    imageURL: uploadedImageURL,
                    createdAt: .now,
                    likedBy: [],
                    dislikedBy: []
                )
                state.posts[post.id] = post
                return post
            }
        } catch {
            if let imageURL {
                await media.deleteImage(at: imageURL)
            }
            throw error
        }
    }

    func deletePost(withID postID: Post.ID, requestedBy userID: User.ID) async throws {
        try await latency.wait()
        let deleted = try await backend.write { state -> Post in
            guard let post = state.posts[postID] else { throw AppError.notFound }
            guard post.authorID == userID else { throw AppError.notPermitted }
            state.posts[postID] = nil
            return post
        }
        if let imageURL = deleted.imageURL {
            await media.deleteImage(at: imageURL)
        }
    }

    func setReaction(_ reaction: Reaction?, on postID: Post.ID, by userID: User.ID) async throws -> Post {
        try await latency.wait()
        return try await backend.write { state in
            guard let post = state.posts[postID] else { throw AppError.notFound }
            let updated = post.applying(reaction, by: userID)
            state.posts[postID] = updated
            return updated
        }
    }
}
