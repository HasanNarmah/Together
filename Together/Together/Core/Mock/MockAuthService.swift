import Foundation

struct MockAuthService: AuthService {
    let backend: MockBackend
    let media: any MediaStorage
    let tokenStore: any SessionTokenStore
    var latency: SimulatedLatency = .realistic

    func restoreSession() async throws -> User? {
        guard let token = tokenStore.token() else { return nil }

        let user = await backend.read { state -> User? in
            guard let userID = state.sessions[token] else { return nil }
            return state.users[userID]
        }
        if user == nil {
            try? tokenStore.clear()
        }
        return user
    }

    func register(_ request: RegistrationRequest) async throws -> User {
        let username = CredentialValidator.normalisedUsername(request.username)
        let email = CredentialValidator.normalisedEmail(request.email)
        let password = request.password
        let accountType = request.accountType

        try CredentialValidator.validateUsername(username)
        try CredentialValidator.validateEmail(email)
        try CredentialValidator.validatePassword(password)
        try await latency.wait()

        // Fail fast before uploading the avatar; the write below re-checks atomically.
        try await backend.read { state in
            try Self.ensureAvailable(email: email, username: username, in: state)
        }

        var avatarURL: URL?
        if let avatarData = request.avatarData {
            avatarURL = try await media.uploadImage(avatarData, to: .avatars)
        }

        let token = UUID().uuidString
        let finalAvatarURL = avatarURL
        do {
            let user = try await backend.write { state in
                try Self.ensureAvailable(email: email, username: username, in: state)
                let user = User(
                    id: UUID().uuidString,
                    username: username,
                    email: email,
                    bio: "",
                    accountType: accountType,
                    avatarURL: finalAvatarURL,
                    privacy: PrivacySettings(),
                    createdAt: .now
                )
                state.users[user.id] = user
                state.credentials[email] = .make(userID: user.id, password: password)
                state.sessions[token] = user.id
                return user
            }
            try tokenStore.save(token)
            return user
        } catch {
            if let avatarURL {
                await media.deleteImage(at: avatarURL)
            }
            throw error
        }
    }

    func signIn(email: String, password: String) async throws -> User {
        let email = CredentialValidator.normalisedEmail(email)
        try CredentialValidator.validateEmail(email)
        guard !password.isEmpty else { throw AppError.invalidCredentials }
        try await latency.wait()

        let token = UUID().uuidString
        let user = try await backend.write { state in
            guard let credential = state.credentials[email], credential.matches(password) else {
                throw AppError.invalidCredentials
            }
            let user = try state.requireUser(credential.userID)
            state.sessions[token] = user.id
            return user
        }
        try tokenStore.save(token)
        return user
    }

    func sendPasswordReset(to email: String) async throws {
        try CredentialValidator.validateEmail(email)
        try await latency.wait()
    }

    func signOut() async throws {
        if let token = tokenStore.token() {
            await backend.write { state in
                state.sessions[token] = nil
            }
        }
        try tokenStore.clear()
    }

    func deleteAccount() async throws {
        guard let token = tokenStore.token() else { throw AppError.notAuthenticated }
        try await latency.wait()

        let orphanedMedia = try await backend.write { state -> [URL] in
            guard let userID = state.sessions[token] else { throw AppError.notAuthenticated }
            return Self.removeAccount(userID, from: &state)
        }
        try tokenStore.clear()

        for url in orphanedMedia {
            await media.deleteImage(at: url)
        }
    }

    private static func ensureAvailable(email: String, username: String, in state: MockBackend.State) throws {
        guard state.credentials[email] == nil else { throw AppError.emailAlreadyInUse }
        guard !state.isUsernameTaken(username) else { throw AppError.usernameAlreadyTaken }
    }

    /// Removes every record tied to the user and returns media that should be deleted.
    private static func removeAccount(_ userID: User.ID, from state: inout MockBackend.State) -> [URL] {
        var media: [URL] = []
        if let avatarURL = state.users[userID]?.avatarURL {
            media.append(avatarURL)
        }

        state.users[userID] = nil
        state.credentials = state.credentials.filter { $0.value.userID != userID }
        state.sessions = state.sessions.filter { $0.value != userID }

        for (postID, post) in state.posts {
            if post.authorID == userID {
                if let imageURL = post.imageURL { media.append(imageURL) }
                state.posts[postID] = nil
            } else if post.reaction(of: userID) != nil {
                state.posts[postID] = post.applying(nil, by: userID)
            }
        }

        let conversationIDs = state.conversations.values
            .filter { $0.participantIDs.contains(userID) }
            .map(\.id)
        for id in conversationIDs {
            state.conversations[id] = nil
            state.messages[id] = nil
        }
        return media
    }
}
