import CoreGraphics

actor ImageStorePreview: IImageStore {
    
    // MARK: - Methods
    
    func load(imageName: ImageName) async throws -> CGImage {
        let context = CGContext(
            data: nil,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 1,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        )!
        
        context.setFillColor(gray: 0.85, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        
        return context.makeImage()!
    }
}
