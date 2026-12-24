import SwiftUI

struct MenuDishCarouselView: View {
    
    // MARK: - Properties
    
    let dishes: [Dish]
    
    @Binding var selectedDishID: Dish.ID?
    
    // MARK: - View
    
    var body: some View {
        GeometryReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: CGFloat.spacing16) {
                    ForEach(dishes) { dish in
                        ImageView(imageName: dish.imageName)
                            .frame(width: proxy.size.width * 0.7)
                            .scrollTransition { content, phase in
                                content
                                    .scaleEffect(phase.isIdentity ? 1 : 0.9)
                                    .opacity(phase.isIdentity ? 1 : 0.4)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, proxy.size.width * 0.15, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $selectedDishID)
            .scrollIndicators(.hidden)
        }
    }
}
