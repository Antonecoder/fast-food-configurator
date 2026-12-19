import ImageIO

protocol IImageStore: Actor {
    
    // MARK: - Methods
    
    func image(imageName: ImageName) async throws -> CGImage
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
    
    func image(imageName: ImageName) async throws -> CGImage {
        if let image = cache[imageName] {
            return image
        }
        
        try Task.checkCancellation()
        
        if let task = loadingTasks[imageName] {
            return try await task.value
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
        
        return try await task.value
    }
}
