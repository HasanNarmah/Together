import Testing
@testable import Together

struct CredentialValidatorTests {
    @Test(arguments: ["user@example.com", "  First.Last+tag@Example.co.uk "])
    func acceptsValidEmails(_ email: String) throws {
        try CredentialValidator.validateEmail(email)
    }

    @Test(arguments: ["", "user", "user@", "@example.com", "user@example", "user @example.com"])
    func rejectsInvalidEmails(_ email: String) {
        #expect(throws: AppError.invalidEmail) {
            try CredentialValidator.validateEmail(email)
        }
    }

    @Test(arguments: ["short1", "lettersonly", "12345678"])
    func rejectsWeakPasswords(_ password: String) {
        #expect(throws: AppError.weakPassword) {
            try CredentialValidator.validatePassword(password)
        }
    }

    @Test func acceptsStrongPassword() throws {
        try CredentialValidator.validatePassword("Together123")
    }

    @Test(arguments: ["ab", "has space", "way_too_long_username_here", "emoji🙂"])
    func rejectsInvalidUsernames(_ username: String) {
        #expect(throws: AppError.invalidUsername) {
            try CredentialValidator.validateUsername(username)
        }
    }

    @Test func normalisesEmail() {
        #expect(CredentialValidator.normalisedEmail("  User@Example.COM ") == "user@example.com")
    }
}
