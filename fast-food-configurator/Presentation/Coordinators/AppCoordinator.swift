import Observation

protocol IAppCoordinatorDependencies: IMenuCoordinatorDependencies, IOrdersCoordinatorDependencies {}

@Observable
final class AppCoordinator {
    
    // MARK: - Nested Types
    
    enum Tab: Hashable {
        
        // MARK: - Cases
        
        case menu
        
        case orders
    }
    
    // MARK: - Private Properties
    
    var selectedTab = Tab.menu
    
    private(set) var menuCoordinator: MenuCoordinator
        
    private(set) var ordersCoordinator: OrdersCoordinator
    
    // MARK: - Initializers
    
    init(dependencies: IAppCoordinatorDependencies) {
        self.menuCoordinator = MenuCoordinator(dependencies: dependencies)
        self.ordersCoordinator = OrdersCoordinator(dependencies: dependencies)
    }
    
}
