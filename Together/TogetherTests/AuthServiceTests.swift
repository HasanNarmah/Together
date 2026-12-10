import Testing
@testable import Together

struct AuthServiceTests {
    @Test func registerCreatesSessionThatCanBeRestored() async throws {
        let environment = TestEnvironment()
        let user = try await environment.registerUser("olena")

        #expect(environment.tokenStore.token() != nil)
        let restored = try await environment.auth.restoreSession()
        #expect(restored == user)
    }

    @Test func duplicateEmailIsRejected() async throws {
        let environment = TestEnvironment()
        _ = try await environment.registerUser("first", email: "same@example.com")

        await #expect(throws: AppError.emailAlreadyInUse) {
            _ = try await environment.registerUser("second", email: "SAME@example.com")
        }
    }

    @Test func duplicateUsernameIsRejectedCaseInsensitively() async throws {
        let environment = TestEnvironment()
        _ = try await environment.registerUser("Andrii", email: "a@example.com")

        await #expect(throws: AppError.usernameAlreadyTaken) {
            _ = try await environment.registerUser("andrii", email: "b@example.com")
        }
    }

    @Test func signInWithWrongPasswordFails() async throws {
        let environment = TestEnvironment()
        _ = try await environment.registerUser("maria")
        try await environment.auth.signOut()

        await #expect(throws: AppError.invalidCredentials) {
            _ = try await environment.auth.signIn(email: "maria@example.com", password: "WrongPass1")
        }
    }

    @Test func signInWithCorrectPasswordSucceeds() async throws {
        let environment = TestEnvironment()
        let registered = try await environment.registerUser("maria")
        try await environment.auth.signOut()
        #expect(environment.tokenStore.token() == nil)

        let signedIn = try await environment.auth.signIn(email: "Maria@Example.com", password: "Password1")
        #expect(signedIn.id == registered.id)
    }

    @Test func signOutInvalidatesSession() async throws {
        let environment = TestEnvironment()
        _ = try await environment.registerUser()
        try await environment.auth.signOut()

        #expect(try await environment.auth.restoreSession() == nil)
    }

    @Test func deleteAccountRemovesUserContentAndConversations() async throws {
        let environment = TestEnvironment.seeded()
        let user = try await environment.registerUser("leaving")
        let post = try await environment.posts.createPost(PostDraft(text: "Hello", imageData: nil), by: user)
        _ = try await environment.posts.setReaction(.like, on: "p1", by: user.id)
        let conversation = try await environment.messaging.startConversation(from: user.id, with: "olena")
        try await environment.messaging.sendMessage("Hi", in: conversation.id, from: user.id)

        try await environment.auth.deleteAccount()

        let state = await environment.backend.read { $0 }
        #expect(state.users[user.id] == nil)
        #expect(state.posts[post.id] == nil)
        #expect(state.posts["p1"]?.likedBy.contains(user.id) == false)
        #expect(state.conversations[conversation.id] == nil)
        #expect(state.credentials["leaving@example.com"] == nil)
        #expect(environment.tokenStore.token() == nil)
    }
}
