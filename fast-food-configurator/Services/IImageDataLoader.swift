import Foundation

nonisolated protocol IImageDataLoader {
    
    // MARK: - Methods
    
    // Loading an image from the network.
    func load(imageName: ImageName) async throws -> Data
}
