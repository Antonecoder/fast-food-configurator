nonisolated protocol IDishFacade {
    
    // MARK: - Methods
    
    func load() async throws -> [Dish]
}

struct DishFacade: IDishFacade {
    
    // MARK: - IDishFacade
    
    @concurrent func load() async throws -> [Dish] {
        // Request delay simulation
        try await Task.sleep(for: .seconds(1))
        
        return [
            Dish(id: "1", name: "Pizza", imageName: ImageName.pizzaReference),
            Dish(id: "2", name: "Salad", imageName: ImageName.saladReference)
        ]
    }
}
