import Observation
import PhotosUI
import SwiftUI

@MainActor
@Observable
final class CreatePostViewModel {
    var text = ""
    var photoSelection: PhotosPickerItem?
    private(set) var imageData: Data?
    private(set) var isProcessingImage = false
    private(set) var isPosting = false
    var errorMessage: String?

    private let repository: any PostRepository

    init(repository: any PostRepository) {
        self.repository = repository
    }

    private var draft: PostDraft {
        PostDraft(text: text, imageData: imageData)
    }

    var canPost: Bool {
        draft.isPostable && !isPosting && !isProcessingImage
    }

    var remainingCharacters: Int {
        PostDraft.maximumTextLength - draft.trimmedText.count
    }

    func loadSelectedPhoto() async {
        guard let photoSelection else { return }
        isProcessingImage = true
        defer { isProcessingImage = false }

        do {
            guard let data = try await photoSelection.loadTransferable(type: Data.self) else {
                throw AppError.imageProcessingFailed
            }
            imageData = try await ImageProcessor.preparedJPEGData(from: data)
        } catch {
            errorMessage = error.userMessage
        }
    }

    func removePhoto() {
        photoSelection = nil
        imageData = nil
    }

    func publish(as author: User) async -> Post? {
        guard canPost else { return nil }
        isPosting = true
        defer { isPosting = false }

        do {
            return try await repository.createPost(draft, by: author)
        } catch {
            errorMessage = error.userMessage
            return nil
        }
    }
}
