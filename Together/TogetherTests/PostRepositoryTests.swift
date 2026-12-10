import Foundation
import Testing
@testable import Together

struct PostRepositoryTests {
    @Test func textOnlyPostIsCreated() async throws {
        let environment = TestEnvironment()
        let author = try await environment.registerUser()

        let post = try await environment.posts.createPost(PostDraft(text: "  Shelter open  ", imageData: nil), by: author)

        #expect(post.text == "Shelter open")
        #expect(post.imageURL == nil)
        #expect(post.authorUsername == author.username)
    }

    @Test func photoOnlyPostIsCreated() async throws {
        let environment = TestEnvironment()
        let author = try await environment.registerUser()

        let post = try await environment.posts.createPost(PostDraft(text: "", imageData: Data([0xFF, 0xD8])), by: author)

        let imageURL = try #require(post.imageURL)
        let stored = try await environment.media.imageData(for: imageURL)
        #expect(stored == Data([0xFF, 0xD8]))
    }

    @Test func emptyPostIsRejected() async throws {
        let environment = TestEnvironment()
        let author = try await environment.registerUser()

        await #expect(throws: AppError.emptyPost) {
            _ = try await environment.posts.createPost(PostDraft(text: "   ", imageData: nil), by: author)
        }
    }

    @Test func feedPagesThroughAllPostsNewestFirst() async throws {
        let environment = TestEnvironment.seeded()
        let total = await environment.backend.read { $0.posts.count }

        var collected: [Post] = []
        var cursor: PostCursor?
        repeat {
            let page = try await environment.posts.feed(after: cursor, limit: 3)
            collected += page.posts
            cursor = page.nextCursor
        } while cursor != nil

        #expect(collected.count == total)
        #expect(Set(collected.map(\.id)).count == total)
        #expect(collected == collected.sorted(by: Post.feedOrder))
    }

    @Test func reactionsToggleAndSwitch() async throws {
        let environment = TestEnvironment.seeded()
        let userID = "maria"

        var post = try await environment.posts.setReaction(.like, on: "p3", by: userID)
        #expect(post.reaction(of: userID) == .like)

        post = try await environment.posts.setReaction(.dislike, on: "p3", by: userID)
        #expect(post.reaction(of: userID) == .dislike)
        #expect(!post.likedBy.contains(userID))

        post = try await environment.posts.setReaction(nil, on: "p3", by: userID)
        #expect(post.reaction(of: userID) == nil)
    }

    @Test func onlyTheAuthorCanDeleteAPost() async throws {
        let environment = TestEnvironment.seeded()

        await #expect(throws: AppError.notPermitted) {
            try await environment.posts.deletePost(withID: "p1", requestedBy: "demo")
        }

        try await environment.posts.deletePost(withID: "p1", requestedBy: "lviv-aid")
        let remaining = try await environment.posts.posts(by: "lviv-aid")
        #expect(!remaining.contains { $0.id == "p1" })
    }

    @Test func toggledReactionClearsWhenTappedTwice() {
        let post = SampleData.previewPost.applying(.like, by: "x")
        #expect(post.toggledReaction(.like, by: "x") == nil)
        #expect(post.toggledReaction(.dislike, by: "x") == .dislike)
    }
}
