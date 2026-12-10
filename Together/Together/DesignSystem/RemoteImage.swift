import SwiftUI
import UIKit

/// Loads images through the injected `ImageLoading` service with an in-memory cache,
/// so the same view works with mock storage today and a CDN later.
struct RemoteImage: View {
    let url: URL?
    var contentMode: ContentMode = .fill

    @Environment(\.dependencies) private var dependencies
    @State private var image: UIImage?
    @State private var didFail = false

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                Rectangle()
                    .fill(.quaternary)
                    .overlay {
                        if didFail {
                            Image(systemName: "photo")
                                .foregroundStyle(.secondary)
                        } else if url != nil {
                            ProgressView()
                        }
                    }
            }
        }
        .task(id: url) { await load() }
    }

    private func load() async {
        guard let url else {
            image = nil
            return
        }
        if let cached = ImageMemoryCache.shared.image(for: url) {
            image = cached
            return
        }

        didFail = false
        do {
            let data = try await dependencies.imageLoader.imageData(for: url)
            guard let decoded = UIImage(data: data) else {
                didFail = true
                return
            }
            let prepared = await decoded.byPreparingForDisplay() ?? decoded
            ImageMemoryCache.shared.insert(prepared, for: url)
            image = prepared
        } catch {
            if !Task.isCancelled {
                didFail = true
            }
        }
    }
}

@MainActor
final class ImageMemoryCache {
    static let shared = ImageMemoryCache()

    private let cache: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    func image(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func insert(_ image: UIImage, for url: URL) {
        cache.setObject(image, forKey: url as NSURL)
    }
}

struct AvatarView: View {
    let url: URL?
    var size: CGFloat = 40

    var body: some View {
        Group {
            if url != nil {
                RemoteImage(url: url)
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.secondary)
                    .background(Color(.systemBackground))
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
    }
}
