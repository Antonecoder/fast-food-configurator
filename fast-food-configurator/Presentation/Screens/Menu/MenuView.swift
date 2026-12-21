import SwiftUI

struct MenuView: View {
    
    // MARK: - Private Properties
    
    @Environment(\.appTheme) private var theme
    
    @State private var viewModel: MenuViewModel
    
    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
        case .loaded(let dishes):
            loaded(dishes)
            
        case .failed:
            Text("Load error")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    // MARK: - Initializers

    init(viewModel: MenuViewModel) {
        self.viewModel = viewModel
    }
    
    // MARK: - View
    
    var body: some View {
        content
            .background(theme.colors.background)
            .task {
                await viewModel.load()
            }
    }
    
    // MARK: - Private Methods
    
    @ViewBuilder
    private func loaded(_ dishes: [Dish]) -> some View {
        if let dish = dishes.first {
            VStack(spacing: 0) {
                ImageView(imageName: dish.imageName)
                    .frame(maxHeight: .infinity)
                
                VStack(spacing: CGFloat.spacing24) {
                    Text(dish.name)
                        .font(theme.fonts.title)
                        .foregroundStyle(theme.colors.textPrimary)
                    
                    Button {
                    } label: {
                        Text("Configure")
                            .font(theme.fonts.button)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.colors.brand)
                }
                .padding(CGFloat.spacing24)
                .frame(maxWidth: .infinity)
                .background(theme.colors.surface)
            }
        } else {
            Text("Menu is empty")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
