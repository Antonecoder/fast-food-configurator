import SwiftUI

@main struct MyApp: App {
    
    // MARK: - Private Properties
    
    private let dependencyContainer = DependencyContainer()
    
    @State private var appCoordinator: AppCoordinator
    
    // MARK: - Initializers
        
    init() {
        appCoordinator = AppCoordinator(dependencies: dependencyContainer)
    }
    
    // MARK: - App
    
    var body: some Scene {
        WindowGroup {
            RootHostView(appCoordinator: appCoordinator)
                .environment(\.imageStore, dependencyContainer.imageStore)
        }
    }
}
