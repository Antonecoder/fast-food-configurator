import SwiftUI

protocol IMenuCoordinatorDependencies: IMenuDependencies {}

@Observable
final class MenuCoordinator {
    
    // MARK: - Dependencies
    
    private let dependencies: IMenuCoordinatorDependencies
    
    // MARK: - Initializers
    
    init(dependencies: IMenuCoordinatorDependencies) {
        self.dependencies = dependencies
    }
    
    // MARK: - Screens
    
    var root: some View {
        let menuAssembly = MenuAssembly(dependencies: dependencies)
        
        return menuAssembly.assemble()
    }
}
