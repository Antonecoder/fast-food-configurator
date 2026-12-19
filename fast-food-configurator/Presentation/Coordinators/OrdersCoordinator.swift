protocol IOrdersCoordinatorDependencies {}

final class OrdersCoordinator {
    
    // MARK: - Dependencies
    
    private let dependencies: IOrdersCoordinatorDependencies
    
    // MARK: - Initializers
    
    init(dependencies: IOrdersCoordinatorDependencies) {
        self.dependencies = dependencies
    }
}
