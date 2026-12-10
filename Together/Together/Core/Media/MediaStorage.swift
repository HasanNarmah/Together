import Foundation

enum MediaFolder: String, Sendable {
    case avatars
    case posts
}

/// Uploads user media and returns a URL that `ImageLoading` can resolve.
protocol MediaStorage: Sendable {
    func uploadImage(_ data: Data, to folder: MediaFolder) async throws -> URL
    func deleteImage(at url: URL) async
}

protocol ImageLoading: Sendable {
    func imageData(for url: URL) async throws -> Data
}

struct URLSessionImageLoader: ImageLoading {
    var session: URLSession = .shared

    func imageData(for url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        if let httpResponse = response as? HTTPURLResponse, !(200..<300).contains(httpResponse.statusCode) {
            throw AppError.network
        }
        return data
    }
}
