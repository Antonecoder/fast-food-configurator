import Observation

@Observable
@MainActor
final class MenuViewModel {
    
    // MARK: - Nested Types
    
    enum State: Equatable {
        
        // MARK: - Cases
        
        case loading
        
        case loaded([Dish])
        
        case failed
    }
    
    // MARK: - Dependencies
    
    private let dishFacade: IDishFacade
    
    // MARK: - Private properties
    
    private(set) var state = State.loading
    
    // MARK: - Initializers
    
    init(dishFacade: IDishFacade) {
        self.dishFacade = dishFacade
    }
    
    // MARK: - Methods
    
    func load() async {
        if case .loaded = state {
            return
        }
        
        state = .loading
        
        do {
            let dishes = try await dishFacade.load()
            
            try Task.checkCancellation()
            
            state = .loaded(dishes)
        } catch is CancellationError {
        } catch {
            guard !Task.isCancelled else { return }
            
            state = .failed
        }
    }
}
