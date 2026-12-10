import Foundation

/// Authentication and account lifecycle (FR1, FR2, FR11).
///
/// Swap `MockAuthService` for a production implementation (for example one backed by
/// Firebase Authentication) in `AppDependencies.live` without touching any feature code.
protocol AuthService: Sendable {
    /// Returns the signed-in user if a valid session is stored, otherwise `nil`.
    func restoreSession() async throws -> User?
    func register(_ request: RegistrationRequest) async throws -> User
    func signIn(email: String, password: String) async throws -> User
    /// Always succeeds for well-formed addresses so the response doesn't reveal which emails are registered.
    func sendPasswordReset(to email: String) async throws
    func signOut() async throws
    /// Permanently removes the account, its posts, conversations and media.
    func deleteAccount() async throws
}
