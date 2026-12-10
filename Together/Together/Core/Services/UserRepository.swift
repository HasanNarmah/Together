import Foundation

/// User profiles, search and personal data (FR8, FR10, NFR2).
protocol UserRepository: Sendable {
    func user(withID id: User.ID) async throws -> User
    func users(withIDs ids: [User.ID]) async throws -> [User]
    /// Only returns users who have chosen to be discoverable.
    func searchUsers(matching query: String, excluding excludedID: User.ID?) async throws -> [User]
    func updateProfile(_ update: ProfileUpdate, for userID: User.ID) async throws -> User
    func updatePrivacy(_ settings: PrivacySettings, for userID: User.ID) async throws -> User
    /// A machine-readable copy of everything stored about the user (GDPR right of access).
    func exportPersonalData(for userID: User.ID) async throws -> Data
}
