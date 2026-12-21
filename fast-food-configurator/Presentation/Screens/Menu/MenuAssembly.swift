import SwiftUI

protocol IMenuDependencies {
    
    // MARK: - Properties
    
    var dishFacade: IDishFacade { get }
}

struct MenuAssembly {
    
    // MARK: - Dependencies
    
    private let dependencies: IMenuDependencies
    
    // MARK: - Initializers
    
    init(dependencies: IMenuDependencies) {
        self.dependencies = dependencies
    }
    
    // MARK: - Methods
    
    func assemble() -> MenuView {
        let viewModel = MenuViewModel(dishFacade: dependencies.dishFacade)
        
        return MenuView(viewModel: viewModel)
    }
}
