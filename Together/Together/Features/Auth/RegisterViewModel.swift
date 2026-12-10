import Observation
import PhotosUI
import SwiftUI

@MainActor
@Observable
final class RegisterViewModel {
    var username = ""
    var email = ""
    var password = ""
    var accountType: AccountType = .individual
    var avatarSelection: PhotosPickerItem?
    private(set) var avatarData: Data?
    private(set) var isSubmitting = false
    private(set) var errorMessage: String?

    private let auth: any AuthService

    init(auth: any AuthService) {
        self.auth = auth
    }

    var canSubmit: Bool {
        !username.isEmpty && !email.isEmpty && !password.isEmpty && !isSubmitting
    }

    func register() async -> User? {
        guard canSubmit else { return nil }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        let request = RegistrationRequest(
            username: username,
            email: email,
            password: password,
            accountType: accountType,
            avatarData: avatarData
        )
        do {
            return try await auth.register(request)
        } catch {
            errorMessage = error.userMessage
            return nil
        }
    }

    func loadAvatar() async {
        guard let avatarSelection else {
            avatarData = nil
            return
        }
        do {
            guard let data = try await avatarSelection.loadTransferable(type: Data.self) else {
                throw AppError.imageProcessingFailed
            }
            avatarData = try await ImageProcessor.preparedJPEGData(from: data, maxPixelSize: 600)
        } catch {
            errorMessage = error.userMessage
        }
    }
}
