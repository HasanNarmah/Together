import Testing
@testable import Together

struct MessagingServiceTests {
    @Test func startingAConversationTwiceReturnsTheSameOne() async throws {
        let environment = TestEnvironment.seeded()

        let first = try await environment.messaging.startConversation(from: "maria", with: "andrii")
        let second = try await environment.messaging.startConversation(from: "andrii", with: "maria")

        #expect(first.id == second.id)
    }

    @Test func cannotMessageUserWhoOptedOut() async throws {
        let environment = TestEnvironment.seeded()
        var privacy = PrivacySettings()
        privacy.allowsMessagesFromAnyone = false
        _ = try await environment.users.updatePrivacy(privacy, for: "andrii")

        await #expect(throws: AppError.recipientNotAcceptingMessages) {
            _ = try await environment.messaging.startConversation(from: "maria", with: "andrii")
        }
    }

    @Test func sentMessagesAreDeliveredThroughTheStream() async throws {
        let environment = TestEnvironment.seeded()
        let conversation = try await environment.messaging.startConversation(from: "maria", with: "olena")

        var iterator = environment.messaging.messages(in: conversation.id).makeAsyncIterator()
        let initial = try await iterator.next()
        #expect(initial?.isEmpty == true)

        try await environment.messaging.sendMessage("Are you safe?", in: conversation.id, from: "maria")
        let updated = try await iterator.next()

        #expect(updated?.map(\.text) == ["Are you safe?"])
    }

    @Test func nonParticipantCannotSend() async throws {
        let environment = TestEnvironment.seeded()
        let conversation = try await environment.messaging.startConversation(from: "maria", with: "olena")

        await #expect(throws: AppError.notPermitted) {
            try await environment.messaging.sendMessage("Hi", in: conversation.id, from: "andrii")
        }
    }

    @Test func emptyMessagesAreRejected() async throws {
        let environment = TestEnvironment.seeded()

        await #expect(throws: AppError.emptyMessage) {
            try await environment.messaging.sendMessage("   ", in: "c1", from: "demo")
        }
    }
}
