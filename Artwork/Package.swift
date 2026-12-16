// swift-tools-version: 5.9
import PackageDescription

// A tool that draws the artwork of the configurator. It is not part of the app.
let package = Package(
    name: "GenerateArtwork",
    targets: [
        .executableTarget(name: "GenerateArtwork", path: "Sources/GenerateArtwork")
    ]
)
