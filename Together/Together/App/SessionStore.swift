import Observation

@MainActor
@Observable
final class SessionStore {
    enum State: Equatable {
        case restoring
        case signedOut
        case signedIn(User)
    }

    private(set) var state: State = .restoring
    private let auth: any AuthService

    init(auth: any AuthService, initialState: State = .restoring) {
        self.auth = auth
        self.state = initialState
    }

    var currentUser: User? {
        if case .signedIn(let user) = state { user } else { nil }
    }

    func restore() async {
        guard state == .restoring else { return }
        do {
            if let user = try await auth.restoreSession() {
                state = .signedIn(user)
            } else {
                state = .signedOut
            }
        } catch {
            state = .signedOut
        }
    }

    func didAuthenticate(as user: User) {
        state = .signedIn(user)
    }

    /// Keeps the session in sync after the user edits their profile or privacy settings.
    func didUpdate(_ user: User) {
        guard case .signedIn(let current) = state, current.id == user.id else { return }
        state = .signedIn(user)
    }

    func signOut() async throws {
        try await auth.signOut()
        state = .signedOut
    }

    func deleteAccount() async throws {
        try await auth.deleteAccount()
        state = .signedOut
    }
}

extension SessionStore {
    static func preview(signedInAs user: User? = SampleData.previewUser) -> SessionStore {
        SessionStore(
            auth: AppDependencies.preview.auth,
            initialState: user.map { .signedIn($0) } ?? .signedOut
        )
    }
}
