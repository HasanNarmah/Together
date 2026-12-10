import CryptoKit
import Foundation

/// An in-memory stand-in for the remote backend, optionally persisted to disk so
/// data survives relaunches during development. All mock services share one instance.
actor MockBackend {
    struct StoredCredential: Codable, Sendable {
        let userID: User.ID
        let salt: String
        let passwordHash: String

        static func make(userID: User.ID, password: String) -> StoredCredential {
            let salt = UUID().uuidString
            return StoredCredential(userID: userID, salt: salt, passwordHash: hash(password, salt: salt))
        }

        func matches(_ password: String) -> Bool {
            Self.hash(password, salt: salt) == passwordHash
        }

        private static func hash(_ password: String, salt: String) -> String {
            SHA256.hash(data: Data((salt + password).utf8))
                .map { String(format: "%02x", $0) }
                .joined()
        }
    }

    struct State: Codable, Sendable {
        var users: [User.ID: User] = [:]
        /// Keyed by normalised email address.
        var credentials: [String: StoredCredential] = [:]
        /// Session token → user.
        var sessions: [String: User.ID] = [:]
        var posts: [Post.ID: Post] = [:]
        var conversations: [Conversation.ID: Conversation] = [:]
        var messages: [Conversation.ID: [Message]] = [:]
        var places: [Place.ID: Place] = [:]
    }

    private var state: State
    private let persistenceURL: URL?
    private var observers: [UUID: AsyncStream<Void>.Continuation] = [:]

    init(state: State = State(), persistenceURL: URL? = nil) {
        self.state = state
        self.persistenceURL = persistenceURL
    }

    /// Loads persisted data if present, otherwise starts from the sample data set.
    static func persistent(at url: URL, seed: () -> State) -> MockBackend {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: url),
           let stored = try? decoder.decode(State.self, from: data) {
            return MockBackend(state: stored, persistenceURL: url)
        }
        return MockBackend(state: seed(), persistenceURL: url)
    }

    func read<T: Sendable>(_ body: @Sendable (State) throws -> T) rethrows -> T {
        try body(state)
    }

    /// Applies a mutation atomically, persists it and notifies observers.
    /// If `body` throws, no changes are kept.
    func write<T: Sendable>(_ body: @Sendable (inout State) throws -> T) rethrows -> T {
        var draft = state
        let result = try body(&draft)
        state = draft
        persist()
        notifyObservers()
        return result
    }

    /// Emits once for every successful write.
    func changes() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let id = UUID()
        observers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeObserver(id) }
        }
        return stream
    }

    /// Re-runs `query` now and after every change, like a real-time database listener.
    nonisolated func observe<T: Sendable>(
        _ query: @escaping @Sendable (State) throws -> T
    ) -> AsyncThrowingStream<T, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let changes = await self.changes()
                    continuation.yield(try await self.read(query))
                    for await _ in changes {
                        continuation.yield(try await self.read(query))
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func removeObserver(_ id: UUID) {
        observers[id] = nil
    }

    private func notifyObservers() {
        for continuation in observers.values {
            continuation.yield()
        }
    }

    private func persist() {
        guard let persistenceURL else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        do {
            try FileManager.default.createDirectory(
                at: persistenceURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try encoder.encode(state).write(to: persistenceURL, options: [.atomic, .completeFileProtection])
        } catch {
            assertionFailure("Failed to persist mock backend: \(error)")
        }
    }
}

extension MockBackend.State {
    func requireUser(_ id: User.ID) throws -> User {
        guard let user = users[id] else { throw AppError.notFound }
        return user
    }

    func isUsernameTaken(_ username: String, excluding userID: User.ID? = nil) -> Bool {
        users.values.contains { user in
            user.id != userID && user.username.caseInsensitiveCompare(username) == .orderedSame
        }
    }
}

/// Simulates network latency so loading states are exercised during development.
struct SimulatedLatency: Sendable {
    var duration: Duration

    static let none = SimulatedLatency(duration: .zero)
    static let realistic = SimulatedLatency(duration: .milliseconds(350))

    func wait() async throws {
        guard duration > .zero else { return }
        try await Task.sleep(for: duration)
    }
}
