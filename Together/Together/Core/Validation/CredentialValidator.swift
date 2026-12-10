import Foundation

enum CredentialValidator {
    static let minimumPasswordLength = 8

    static func normalisedEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func normalisedUsername(_ username: String) -> String {
        username.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func validateEmail(_ email: String) throws {
        let pattern = #/^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$/#
        guard normalisedEmail(email).wholeMatch(of: pattern) != nil else {
            throw AppError.invalidEmail
        }
    }

    static func validatePassword(_ password: String) throws {
        let hasLetter = password.contains(where: \.isLetter)
        let hasNumber = password.contains(where: \.isNumber)
        guard password.count >= minimumPasswordLength, hasLetter, hasNumber else {
            throw AppError.weakPassword
        }
    }

    static func validateUsername(_ username: String) throws {
        let pattern = #/^[A-Za-z0-9._]{3,24}$/#
        guard normalisedUsername(username).wholeMatch(of: pattern) != nil else {
            throw AppError.invalidUsername
        }
    }
}
