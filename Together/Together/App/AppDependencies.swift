import SwiftUI

/// The composition root. Features depend only on these protocols, so connecting a
/// real backend means providing new implementations here and nowhere else.
struct AppDependencies: Sendable {
    let auth: any AuthService
    let users: any UserRepository
    let posts: any PostRepository
    let nearby: any NearbyRepository
    let messaging: any MessagingService
    let imageLoader: any ImageLoading
    let location: any LocationProviding

    static func mock(
        backend: MockBackend,
        mediaDirectory: URL,
        tokenStore: any SessionTokenStore,
        latency: SimulatedLatency,
        location: any LocationProviding,
        simulatesReplies: Bool
    ) -> AppDependencies {
        let media = MockMediaStorage(directory: mediaDirectory)
        return AppDependencies(
            auth: MockAuthService(backend: backend, media: media, tokenStore: tokenStore, latency: latency),
            users: MockUserRepository(backend: backend, media: media, latency: latency),
            posts: MockPostRepository(backend: backend, media: media, latency: latency),
            nearby: MockNearbyRepository(backend: backend, latency: latency),
            messaging: MockMessagingService(backend: backend, latency: latency, simulatesReplies: simulatesReplies),
            imageLoader: media,
            location: location
        )
    }

    /// Dependencies used by the running app. Replace the mock services with
    /// production implementations when the backend is ready.
    static func live() -> AppDependencies {
        let storageDirectory = URL.applicationSupportDirectory.appending(path: "MockBackend", directoryHint: .isDirectory)
        let backend = MockBackend.persistent(at: storageDirectory.appending(path: "store.json")) {
            SampleData.makeState()
        }
        return .mock(
            backend: backend,
            mediaDirectory: storageDirectory.appending(path: "Media", directoryHint: .isDirectory),
            tokenStore: KeychainTokenStore(),
            latency: .realistic,
            location: DeviceLocationProvider(),
            simulatesReplies: true
        )
    }

    /// In-memory dependencies for SwiftUI previews.
    static let preview: AppDependencies = .mock(
        backend: MockBackend(state: SampleData.makeState()),
        mediaDirectory: URL.temporaryDirectory.appending(path: "PreviewMedia", directoryHint: .isDirectory),
        tokenStore: InMemoryTokenStore(),
        latency: .none,
        location: StaticLocationProvider(update: .location(Coordinate(latitude: 49.84, longitude: 24.03))),
        simulatesReplies: true
    )
}

extension EnvironmentValues {
    @Entry var dependencies: AppDependencies = .preview
}
