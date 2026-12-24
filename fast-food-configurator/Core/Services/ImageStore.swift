import ImageIO

protocol IImageStore: Actor {
    
    // MARK: - Methods
    
    func load(imageName: ImageName) async throws -> CGImage
}

actor ImageStore: IImageStore {
    
    // MARK: - Dependencies
    
    private let imageDataLoader: IImageDataLoader
    private let imageDataDecoder: IImageDataDecoder
    
    // MARK: - Static Properties
    
    private static let defaultCacheCostLimit = 32 * 1024 * 1024
    
    // MARK: - Private Properties
    
    private let cacheCostLimit: Int
    
    private var cacheCost: Int {
        cache.values.reduce(0) { $0 + $1.bytesPerRow * $1.height }
    }
    
    private var cache = [ImageName: CGImage]()
    private var cacheOrder = [ImageName]()
    private var loadingTasks = [ImageName: Task<CGImage, Error>]()
    
    // MARK: - Initializers
    
    init(imageDataLoader: any IImageDataLoader,
         imageDataDecoder: any IImageDataDecoder,
         cacheCostLimit: Int = defaultCacheCostLimit) {
        self.imageDataLoader = imageDataLoader
        self.imageDataDecoder = imageDataDecoder
        self.cacheCostLimit = cacheCostLimit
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
            
            store(image, imageName)
            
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
    
    private func store(_ image: CGImage, _ imageName: ImageName) {
        if cache.updateValue(image, forKey: imageName) == nil {
            cacheOrder.append(imageName)
        }
        
        while cacheCost > cacheCostLimit, let oldest = cacheOrder.first {
            cacheOrder.removeFirst()
            
            cache[oldest] = nil
        }
    }
}
