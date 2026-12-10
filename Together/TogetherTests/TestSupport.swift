import Foundation
@testable import Together

/// A fresh, in-memory backend with no simulated latency for each test.
struct TestEnvironment {
    let backend: MockBackend
    let tokenStore: InMemoryTokenStore
    let media: MockMediaStorage

    init(state: MockBackend.State = MockBackend.State()) {
        backend = MockBackend(state: state)
        tokenStore = InMemoryTokenStore()
        media = MockMediaStorage(
            directory: URL.temporaryDirectory.appending(path: "TogetherTests-\(UUID().uuidString)")
        )
    }

    static func seeded() -> TestEnvironment {
        TestEnvironment(state: SampleData.makeState())
    }

    var auth: MockAuthService {
        MockAuthService(backend: backend, media: media, tokenStore: tokenStore, latency: .none)
    }

    var users: MockUserRepository {
        MockUserRepository(backend: backend, media: media, latency: .none)
    }

    var posts: MockPostRepository {
        MockPostRepository(backend: backend, media: media, latency: .none)
    }

    var nearby: MockNearbyRepository {
        MockNearbyRepository(backend: backend, latency: .none)
    }

    var messaging: MockMessagingService {
        MockMessagingService(backend: backend, latency: .none, simulatesReplies: false)
    }

    func registerUser(_ username: String = "tester", email: String? = nil) async throws -> User {
        try await auth.register(RegistrationRequest(
            username: username,
            email: email ?? "\(username)@example.com",
            password: "Password1",
            accountType: .individual,
            avatarData: nil
        ))
    }
}
