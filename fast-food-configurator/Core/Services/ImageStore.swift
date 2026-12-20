import ImageIO

protocol IImageStore: Actor {
    
    // MARK: - Methods
    
    func load(imageName: ImageName) async throws -> CGImage
}

actor ImageStore: IImageStore {
    
    // MARK: - Dependencies
    
    private let imageDataLoader: IImageDataLoader
    private let imageDataDecoder: IImageDataDecoder
    
    // MARK: - Private Properties
    
    private var cache = [ImageName: CGImage]()
    private var loadingTasks = [ImageName: Task<CGImage, Error>]()
    
    // MARK: - Initializers
    
    init(imageDataLoader: any IImageDataLoader,
         imageDataDecoder: any IImageDataDecoder) {
        self.imageDataLoader = imageDataLoader
        self.imageDataDecoder = imageDataDecoder
    }
    
    // MARK: - IImageStore
    
    func load(imageName: ImageName) async throws -> CGImage {
        if let image = cache[imageName] {
            return image
        }
        
        try Task.checkCancellation()
        
        if let task = loadingTasks[imageName] {
            return try await load(task)
        }
  
        let task = Task { [imageDataLoader, imageDataDecoder] in
            defer {
                loadingTasks[imageName] = nil
            }
            
            let data = try await imageDataLoader.load(imageName: imageName)
            
            let image = try await imageDataDecoder.decode(data: data)
            
            cache[imageName] = image
            
            return image
        }
        
        loadingTasks[imageName] = task
        
        return try await load(task)
    }
    
    // MARK: - Private Methods
    
    private func load(_ task: Task<CGImage, Error>) async throws -> CGImage {
        let image = try await task.value
        
        try Task.checkCancellation()
        
        return image
    }
}
