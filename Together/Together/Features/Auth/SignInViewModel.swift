import Observation

@MainActor
@Observable
final class SignInViewModel {
    var email = ""
    var password = ""
    private(set) var isSubmitting = false
    private(set) var errorMessage: String?

    private let auth: any AuthService

    init(auth: any AuthService) {
        self.auth = auth
    }

    var canSubmit: Bool {
        !email.isEmpty && !password.isEmpty && !isSubmitting
    }

    func signIn() async -> User? {
        guard canSubmit else { return nil }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        do {
            return try await auth.signIn(email: email, password: password)
        } catch {
            errorMessage = error.userMessage
            return nil
        }
    }
}
