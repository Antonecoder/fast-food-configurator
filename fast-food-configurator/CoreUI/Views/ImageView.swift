import SwiftUI

struct ImageView: View {
    
    // MARK: - Private Properties
    
    @Environment(\.imageStore) private var imageStore
    
    @State private var image: CGImage?
    @State private var isFailed = false
    
    private let imageName: ImageName
    
    @ViewBuilder
    private var content: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .resizable()
                .scaledToFit()
        } else if isFailed {
            Image(systemName: "photo")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.secondary)
        } else {
            ProgressView()
        }
    }
    
    // MARK: - Initializers
    
    init(imageName: ImageName) {
        self.imageName = imageName
    }
    
    // MARK: - View
    
    var body: some View {
        content
            .task(id: imageName) {
                await loadImage()
            }
    }
    
    // MARK: - Private Methods
    
    private func loadImage() async {
        image = nil
        isFailed = false
        
        do {
            let image = try await imageStore.load(imageName: imageName)
            
            try Task.checkCancellation()
            
            self.image = image
        } catch is CancellationError {
        } catch {
            guard !Task.isCancelled else { return }
            
            isFailed = true
        }
    }
}

extension EnvironmentValues {
    @Entry var imageStore: IImageStore = ImageStorePreview()
}
