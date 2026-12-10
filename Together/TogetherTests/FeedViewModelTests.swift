import Testing
@testable import Together

@MainActor
struct FeedViewModelTests {
    @Test func loadsFirstPage() async {
        let environment = TestEnvironment.seeded()
        let viewModel = FeedViewModel(repository: environment.posts, currentUserID: "demo", pageSize: 5)

        await viewModel.loadIfNeeded()

        #expect(viewModel.phase == .loaded)
        #expect(viewModel.posts.count == 5)
        #expect(viewModel.hasMore)
    }

    @Test func loadsMoreWhenReachingTheEnd() async throws {
        let environment = TestEnvironment.seeded()
        let viewModel = FeedViewModel(repository: environment.posts, currentUserID: "demo", pageSize: 5)
        await viewModel.loadIfNeeded()

        let last = try #require(viewModel.posts.last)
        await viewModel.loadMoreIfNeeded(after: last)

        #expect(viewModel.posts.count == 8)
        #expect(!viewModel.hasMore)
    }

    @Test func togglingReactionUpdatesPost() async throws {
        let environment = TestEnvironment.seeded()
        let viewModel = FeedViewModel(repository: environment.posts, currentUserID: "demo")
        await viewModel.loadIfNeeded()
        let post = try #require(viewModel.posts.first { $0.id == "p3" })

        await viewModel.toggle(.like, on: post)

        #expect(viewModel.posts.first { $0.id == "p3" }?.reaction(of: "demo") == .like)
        let stored = await environment.backend.read { $0.posts["p3"] }
        #expect(stored?.likedBy.contains("demo") == true)
    }

    @Test func deletingSomeoneElsesPostIsIgnored() async throws {
        let environment = TestEnvironment.seeded()
        let viewModel = FeedViewModel(repository: environment.posts, currentUserID: "demo")
        await viewModel.loadIfNeeded()
        let othersPost = try #require(viewModel.posts.first { $0.authorID != "demo" })

        await viewModel.delete(othersPost)

        #expect(viewModel.posts.contains(othersPost))
    }
}
