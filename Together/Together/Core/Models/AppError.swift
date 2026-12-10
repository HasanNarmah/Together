import Foundation

enum AppError: LocalizedError, Equatable, Sendable {
    case invalidEmail
    case weakPassword
    case invalidUsername
    case invalidCredentials
    case emailAlreadyInUse
    case usernameAlreadyTaken
    case emptyPost
    case postTooLong
    case emptyMessage
    case messageTooLong
    case invalidReport
    case notAuthenticated
    case notFound
    case notPermitted
    case recipientNotAcceptingMessages
    case imageProcessingFailed
    case storageFailure
    case network

    var errorDescription: String? {
        switch self {
        case .invalidEmail: "Enter a valid email address."
        case .weakPassword: "Use at least 8 characters, including a letter and a number."
        case .invalidUsername: "Usernames are 3–24 characters and can contain letters, numbers, full stops and underscores."
        case .invalidCredentials: "The email or password is incorrect."
        case .emailAlreadyInUse: "An account with this email already exists."
        case .usernameAlreadyTaken: "That username is already taken."
        case .emptyPost: "Add some text or a photo before posting."
        case .postTooLong: "Posts can be up to \(PostDraft.maximumTextLength) characters."
        case .emptyMessage: "Messages can't be empty."
        case .messageTooLong: "Messages can be up to \(Message.maximumLength) characters."
        case .invalidReport: "Add a short title describing the unsafe area."
        case .notAuthenticated: "Your session has expired. Please sign in again."
        case .notFound: "This content is no longer available."
        case .notPermitted: "You don't have permission to do that."
        case .recipientNotAcceptingMessages: "This person isn't accepting new messages."
        case .imageProcessingFailed: "That image couldn't be used. Try a different photo."
        case .storageFailure: "Something went wrong saving your data. Please try again."
        case .network: "Couldn't connect. Check your connection and try again."
        }
    }
}

extension Error {
    /// A message that is safe to show to the user.
    var userMessage: String {
        if let appError = self as? AppError, let description = appError.errorDescription {
            return description
        }
        if self is URLError {
            return AppError.network.errorDescription ?? ""
        }
        return "Something went wrong. Please try again."
    }
}
