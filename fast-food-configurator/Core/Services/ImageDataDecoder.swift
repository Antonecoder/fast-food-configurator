import Foundation
import ImageIO

enum ImageDataDecoderError: Error {
    
    // MARK: - Cases
    
    case decodeError
}

nonisolated protocol IImageDataDecoder {
    
    // MARK: - Methods
    
    func decode(data: Data) async throws -> CGImage
}

struct ImageDataDecoder: IImageDataDecoder {
    
    // MARK: - IImageDataDecoder
    
    @concurrent func decode(data: Data) async throws -> CGImage {
        let options = [
            // Without the option ImageIO only reads the header here and decodes the pixels at the first
            // drawing. That would happen on the main thread and freeze the screen when the picture appears.
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 1024,
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true
        ] as CFDictionary

        guard let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options) else {
            throw ImageDataDecoderError.decodeError
        }
        
        return image
    }
}
