import SwiftUI

struct MenuHostView: View {
    
    // MARK: - Properties
    
    @Bindable var coordinator: MenuCoordinator
    
    // MARK: - View
    
    var body: some View {
        NavigationStack {
            coordinator.root
        }
    }
}
