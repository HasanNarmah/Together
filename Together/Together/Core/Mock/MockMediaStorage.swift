import Foundation

/// Stores images on disk and hands back `mock-media:` URLs that only this type can resolve,
/// mirroring how a cloud storage bucket returns download URLs.
struct MockMediaStorage: MediaStorage, ImageLoading {
    static let scheme = "mock-media"

    let directory: URL
    var remoteLoader: any ImageLoading = URLSessionImageLoader()

    func uploadImage(_ data: Data, to folder: MediaFolder) async throws -> URL {
        let fileName = "\(folder.rawValue)-\(UUID().uuidString).jpg"
        var components = URLComponents()
        components.scheme = Self.scheme
        components.path = "/\(fileName)"

        guard let url = components.url else { throw AppError.storageFailure }

        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: directory.appending(path: fileName), options: [.atomic, .completeFileProtection])
        } catch {
            throw AppError.storageFailure
        }
        return url
    }

    func deleteImage(at url: URL) async {
        guard url.scheme == Self.scheme else { return }
        try? FileManager.default.removeItem(at: directory.appending(path: url.lastPathComponent))
    }

    func imageData(for url: URL) async throws -> Data {
        guard url.scheme == Self.scheme else {
            return try await remoteLoader.imageData(for: url)
        }
        do {
            return try Data(contentsOf: directory.appending(path: url.lastPathComponent))
        } catch {
            throw AppError.notFound
        }
    }
}
