import Foundation
import ImageIO
import UniformTypeIdentifiers

enum ImageProcessor {
    /// Downscales and re-encodes an image as JPEG off the main thread.
    /// Re-encoding also strips metadata such as GPS location, which matters for
    /// people sharing photos from sensitive locations.
    static func preparedJPEGData(
        from data: Data,
        maxPixelSize: Int = 1_600,
        compressionQuality: Double = 0.8
    ) async throws -> Data {
        let result = await Task.detached(priority: .userInitiated) {
            encode(data, maxPixelSize: maxPixelSize, compressionQuality: compressionQuality)
        }.value

        guard let result else { throw AppError.imageProcessingFailed }
        return result
    }

    private static func encode(_ data: Data, maxPixelSize: Int, compressionQuality: Double) -> Data? {
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]

        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            return nil
        }

        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output, UTType.jpeg.identifier as CFString, 1, nil
        ) else {
            return nil
        }

        let destinationOptions: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: compressionQuality
        ]
        CGImageDestinationAddImage(destination, image, destinationOptions as CFDictionary)

        guard CGImageDestinationFinalize(destination) else { return nil }
        return output as Data
    }
}
