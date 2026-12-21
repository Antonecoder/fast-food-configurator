protocol IDependencyContainer: IAppCoordinatorDependencies {
    
    // MARK: - Properties
    
    var imageStore: IImageStore { get }
}

final class DependencyContainer: IDependencyContainer {
    
    // MARK: - IDependencyContainer
    
    var imageStore: IImageStore {
        _imageStore
    }
    
    var dishFacade: IDishFacade {
        _dishFacade
    }
    
    // MARK: - Private Singleton
    
    private lazy var _imageDataLoader: IImageDataLoader = SimulatedImageDataLoader()
    
    private lazy var _imageDataDecoder: IImageDataDecoder = ImageDataDecoder()
    
    private lazy var _imageStore: IImageStore = ImageStore(
        imageDataLoader: _imageDataLoader,
        imageDataDecoder: _imageDataDecoder
    )
    
    private lazy var _dishFacade: IDishFacade = DishFacade()
    
    // MARK: - Private Transient
}
