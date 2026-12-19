import SwiftUI

protocol IMenuDependencies {
    
    // MARK: - Properties
    
    var imageStore: IImageStore { get }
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
        let viewModel = MenuViewModel()
        
        return MenuView(viewModel: viewModel)
    }
}
