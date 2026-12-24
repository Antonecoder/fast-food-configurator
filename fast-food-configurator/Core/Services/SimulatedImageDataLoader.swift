import Foundation

enum SimulatedImageDataLoadError: Error {
    
    // MARK: - Cases
    
    case urlResourceError(String)
}

// Simulates loading an image from the network or disk cache.
struct SimulatedImageDataLoader: IImageDataLoader {
    
    // MARK: - IImageDataLoader
    
    @concurrent func load(imageName: ImageName) async throws -> Data {
        // Request delay simulation
        try await Task.sleep(for: .seconds(1))
        
        guard let url = Bundle.main.url(forResource: imageName.rawValue, withExtension: "png") else {
            throw SimulatedImageDataLoadError.urlResourceError(imageName.rawValue)
        }
        
        return try Data(contentsOf: url)
    }
}
