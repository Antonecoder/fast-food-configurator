import SwiftUI

struct RootHostView: View {
    
    // MARK: - Properties
    
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var appCoordinator: AppCoordinator
    
    // MARK: - View

    var body: some View {
        let theme: AppTheme = colorScheme == .dark ? .dark : .light
        
        TabView(selection: $appCoordinator.selectedTab) {
            MenuHostView(coordinator: appCoordinator.menuCoordinator)
                .tabItem {
                    Label("Menu", systemImage: "fork.knife")
                }
                .tag(AppCoordinator.Tab.menu)

//            OrdersHostView(coordinator: appCoordinator.ordersCoordinator)
//                .tabItem {
//                    Label("Orders", systemImage: "list.clipboard")
//                }
//                .tag(AppCoordinator.Tab.orders)
        }
        .tint(theme.colors.brand)
        .environment(\.appTheme, theme)
    }
}
