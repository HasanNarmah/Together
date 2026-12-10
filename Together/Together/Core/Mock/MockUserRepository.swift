import Foundation

struct MockUserRepository: UserRepository {
    static let maximumSearchResults = 50

    let backend: MockBackend
    let media: any MediaStorage
    var latency: SimulatedLatency = .realistic

    func user(withID id: User.ID) async throws -> User {
        try await latency.wait()
        return try await backend.read { try $0.requireUser(id) }
    }

    func users(withIDs ids: [User.ID]) async throws -> [User] {
        try await latency.wait()
        return await backend.read { state in ids.compactMap { state.users[$0] } }
    }

    func searchUsers(matching query: String, excluding excludedID: User.ID?) async throws -> [User] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        try await latency.wait()

        return await backend.read { state in
            state.users.values
                .filter { $0.id != excludedID && $0.privacy.isDiscoverableInSearch }
                .filter { $0.username.localizedCaseInsensitiveContains(query) }
                .sorted { $0.username.localizedCaseInsensitiveCompare($1.username) == .orderedAscending }
                .prefix(Self.maximumSearchResults)
                .map { $0 }
        }
    }

    func updateProfile(_ update: ProfileUpdate, for userID: User.ID) async throws -> User {
        let username = CredentialValidator.normalisedUsername(update.username)
        let bio = String(update.bio.trimmingCharacters(in: .whitespacesAndNewlines).prefix(160))
        try CredentialValidator.validateUsername(username)
        try await latency.wait()

        let previousAvatarURL = try await backend.read { state -> URL? in
            guard !state.isUsernameTaken(username, excluding: userID) else { throw AppError.usernameAlreadyTaken }
            return try state.requireUser(userID).avatarURL
        }

        var newAvatarURL = previousAvatarURL
        if let data = update.newAvatarData {
            newAvatarURL = try await media.uploadImage(data, to: .avatars)
        } else if update.removesAvatar {
            newAvatarURL = nil
        }

        let avatarURL = newAvatarURL
        let user = try await backend.write { state in
            guard !state.isUsernameTaken(username, excluding: userID) else { throw AppError.usernameAlreadyTaken }
            var user = try state.requireUser(userID)
            user.username = username
            user.bio = bio
            user.avatarURL = avatarURL
            state.users[userID] = user

            // Posts carry a denormalised copy of author details, as a document database would.
            for (postID, post) in state.posts where post.authorID == userID {
                var updated = post
                updated.authorUsername = username
                updated.authorAvatarURL = avatarURL
                state.posts[postID] = updated
            }
            return user
        }

        if let previousAvatarURL, previousAvatarURL != avatarURL {
            await media.deleteImage(at: previousAvatarURL)
        }
        return user
    }

    func updatePrivacy(_ settings: PrivacySettings, for userID: User.ID) async throws -> User {
        try await latency.wait()
        return try await backend.write { state in
            var user = try state.requireUser(userID)
            user.privacy = settings
            state.users[userID] = user
            return user
        }
    }

    func exportPersonalData(for userID: User.ID) async throws -> Data {
        try await latency.wait()
        let export = try await backend.read { state in
            PersonalDataExport(
                exportedAt: .now,
                profile: try state.requireUser(userID),
                posts: state.posts.values.filter { $0.authorID == userID }.sorted(by: Post.feedOrder),
                messagesSent: state.messages.values.flatMap { $0 }.filter { $0.senderID == userID }
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(export)
    }
}

struct PersonalDataExport: Codable, Sendable {
    let exportedAt: Date
    let profile: User
    let posts: [Post]
    let messagesSent: [Message]
}
