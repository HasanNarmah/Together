import Foundation

enum AccountType: String, Codable, CaseIterable, Identifiable, Sendable {
    case individual
    case organisation

    var id: Self { self }

    var title: String {
        switch self {
        case .individual: "Individual"
        case .organisation: "Organisation"
        }
    }

    var summary: String {
        switch self {
        case .individual: "For people and families looking to stay connected."
        case .organisation: "For communities, charities and relief groups sharing updates."
        }
    }
}

/// User-controlled privacy choices (GDPR, NFR2).
struct PrivacySettings: Codable, Hashable, Sendable {
    var isDiscoverableInSearch = true
    var allowsLocationServices = true
    var allowsMessagesFromAnyone = true
}

struct User: Identifiable, Codable, Hashable, Sendable {
    typealias ID = String

    let id: ID
    var username: String
    var email: String
    var bio: String
    var accountType: AccountType
    var avatarURL: URL?
    var privacy: PrivacySettings
    let createdAt: Date
}

struct RegistrationRequest: Sendable {
    var username: String
    var email: String
    var password: String
    var accountType: AccountType
    var avatarData: Data?
}

struct ProfileUpdate: Sendable {
    var username: String
    var bio: String
    var newAvatarData: Data?
    var removesAvatar = false
}
