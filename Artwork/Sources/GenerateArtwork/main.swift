// Draws the artwork for the configurator as transparent PNG files:
//
//     swift run --package-path Artwork GenerateArtwork [output-directory]
//
// Run it from the root of the repository; without an argument it writes to Artwork/png.
//
// Layout rule: every image that can sit on top of a dish shares one 1024×1024 canvas,
// with the dish always at the same place. The files therefore line up exactly when they
// are stacked in a ZStack. Sprites are single pieces drawn at the same scale.
// The same seed always produces the same picture, and overview.png shows each set at once.

import Foundation

let arguments = CommandLine.arguments
let output = URL(fileURLWithPath: arguments.count > 1 ? arguments[1] : "Artwork/png", isDirectory: true)
generatePizza(to: output.appendingPathComponent("pizza", isDirectory: true))
generateSalad(to: output.appendingPathComponent("salad", isDirectory: true))
