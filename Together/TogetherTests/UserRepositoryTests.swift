import Foundation
import Testing
@testable import Together

struct UserRepositoryTests {
    @Test func searchMatchesPartialUsernamesAndExcludesSelf() async throws {
        let environment = TestEnvironment.seeded()

        let results = try await environment.users.searchUsers(matching: "a", excluding: "maria")

        #expect(!results.isEmpty)
        #expect(!results.contains { $0.id == "maria" })
        #expect(results.allSatisfy { $0.username.localizedCaseInsensitiveContains("a") })
    }

    @Test func undiscoverableUsersAreHiddenFromSearch() async throws {
        let environment = TestEnvironment.seeded()
        var privacy = PrivacySettings()
        privacy.isDiscoverableInSearch = false
        _ = try await environment.users.updatePrivacy(privacy, for: "olena")

        let results = try await environment.users.searchUsers(matching: "olena", excluding: nil)

        #expect(results.isEmpty)
    }

    @Test func emptyQueryReturnsNothing() async throws {
        let environment = TestEnvironment.seeded()
        #expect(try await environment.users.searchUsers(matching: "  ", excluding: nil).isEmpty)
    }

    @Test func profileUpdatePropagatesToPosts() async throws {
        let environment = TestEnvironment.seeded()

        _ = try await environment.users.updateProfile(ProfileUpdate(username: "olena_kovalenko", bio: "Hi"), for: "olena")

        let posts = try await environment.posts.posts(by: "olena")
        #expect(!posts.isEmpty)
        #expect(posts.allSatisfy { $0.authorUsername == "olena_kovalenko" })
    }

    @Test func cannotTakeAnotherUsersUsername() async throws {
        let environment = TestEnvironment.seeded()

        await #expect(throws: AppError.usernameAlreadyTaken) {
            _ = try await environment.users.updateProfile(ProfileUpdate(username: "Andrii.M", bio: ""), for: "olena")
        }
    }

    @Test func exportContainsProfileAndPosts() async throws {
        let environment = TestEnvironment.seeded()

        let data = try await environment.users.exportPersonalData(for: "olena")
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let export = try decoder.decode(PersonalDataExport.self, from: data)

        #expect(export.profile.id == "olena")
        #expect(export.posts.allSatisfy { $0.authorID == "olena" })
        #expect(!export.posts.isEmpty)
    }
}
