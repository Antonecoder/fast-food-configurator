import SwiftUI

struct MenuView: View {
    
    // MARK: - Properties
    
    @State private var viewModel: MenuViewModel
    
    // MARK: - Initializers

    init(viewModel: MenuViewModel) {
        self.viewModel = viewModel
    }
    
    // MARK: - View
    
    var body: some View {
        ImageView(imageName: .pizzaReference)
    }
}
