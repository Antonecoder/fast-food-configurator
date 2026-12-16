import CoreGraphics
import Foundation
import ImageIO

// MARK: - Deterministic randomness

/// A generator with a fixed seed: the same seed always gives the same picture.
struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func double(_ range: ClosedRange<Double>) -> Double { .random(in: range, using: &self) }
    mutating func unit(_ range: ClosedRange<CGFloat>) -> CGFloat { .random(in: range, using: &self) }
    mutating func angle() -> CGFloat { .random(in: 0..<(2 * .pi), using: &self) }
    mutating func int(_ range: ClosedRange<Int>) -> Int { .random(in: range, using: &self) }
    mutating func bool() -> Bool { .random(using: &self) }

    /// A random point inside a disc, spread evenly over its area.
    mutating func point(in center: CGPoint, radius: CGFloat) -> CGPoint {
        let distance = radius * unit(0...1).squareRoot()
        let direction = angle()
        return center + CGPoint(x: distance * cos(direction), y: distance * sin(direction))
    }

    /// A random point on a ring: a disc with a hole in the middle.
    mutating func point(in center: CGPoint, from inner: CGFloat, to outer: CGFloat) -> CGPoint {
        let distance = sqrt(unit(inner * inner...outer * outer))
        let direction = angle()
        return center + CGPoint(x: distance * cos(direction), y: distance * sin(direction))
    }
}

// MARK: - Points

extension CGPoint {
    static func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint { CGPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y) }
    static func - (lhs: CGPoint, rhs: CGPoint) -> CGPoint { CGPoint(x: lhs.x - rhs.x, y: lhs.y - rhs.y) }
    static func * (point: CGPoint, scale: CGFloat) -> CGPoint { CGPoint(x: point.x * scale, y: point.y * scale) }
    static func / (point: CGPoint, scale: CGFloat) -> CGPoint { CGPoint(x: point.x / scale, y: point.y / scale) }
}

func xy(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

/// Turns a point around the origin.
func turned(_ point: CGPoint, by angle: CGFloat) -> CGPoint {
    CGPoint(x: point.x * cos(angle) - point.y * sin(angle), y: point.x * sin(angle) + point.y * cos(angle))
}

/// The point at `t` (0 to 1) along a quadratic Bézier curve.
func onCurve(from start: CGPoint, control: CGPoint, to end: CGPoint, at t: CGFloat) -> CGPoint {
    let rest = 1 - t
    return start * (rest * rest) + control * (2 * rest * t) + end * (t * t)
}

// MARK: - Colors

let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, _ alpha: Double = 1) -> CGColor {
    CGColor(colorSpace: sRGB, components: [
        Double((hex >> 16) & 0xFF) / 255,
        Double((hex >> 8) & 0xFF) / 255,
        Double(hex & 0xFF) / 255,
        alpha,
    ])!
}

/// One band of a gradient. `at` is its position: 0 is the start, 1 is the end.
func stop(_ at: Double, _ hex: UInt32, _ alpha: Double = 1) -> (at: Double, color: CGColor) {
    (at, color(hex, alpha))
}

/// Mixes two colours: 0 gives the first, 1 the second.
func blend(_ first: UInt32, _ second: UInt32, _ amount: Double) -> UInt32 {
    func channel(_ shift: UInt32) -> UInt32 {
        let from = Double((first >> shift) & 0xFF)
        let to = Double((second >> shift) & 0xFF)
        return UInt32((from + (to - from) * amount).rounded())
    }
    return channel(16) << 16 | channel(8) << 8 | channel(0)
}

// MARK: - Canvas

/// A transparent bitmap to draw on. Coordinates start in the top-left corner, like in an image file.
final class Canvas {
    /// Every image is 1024×1024, with the dish in the middle.
    static let size: CGFloat = 1024
    static let center = xy(size / 2, size / 2)

    let context: CGContext

    init(width: CGFloat = Canvas.size, height: CGFloat = Canvas.size) {
        context = CGContext(
            data: nil,
            width: Int(width),
            height: Int(height),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: sRGB,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        // CoreGraphics starts with the origin in the bottom-left corner; flip it.
        context.translateBy(x: 0, y: height)
        context.scaleBy(x: 1, y: -1)
    }

    var image: CGImage { context.makeImage()! }

    static func save(_ image: CGImage, as name: String, in folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(name)
        let destination = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, image, nil)
        precondition(CGImageDestinationFinalize(destination), "Could not write \(url.path)")
        print(url.path)
    }
}

extension CGContext {
    /// Draws with everything outside the path cut away.
    func clipped(to path: CGPath, _ draw: () -> Void) {
        saveGState()
        addPath(path)
        clip()
        draw()
        restoreGState()
    }

    /// Draws with a soft shadow underneath, as if the shape lies on top of something.
    /// The light comes from the top-left, so shadows normally go right and down.
    /// (CoreGraphics measures shadow offsets in its own unflipped coordinates, hence the negated y.)
    func withShadow(right: CGFloat, down: CGFloat, blur: CGFloat, _ shadow: CGColor, _ draw: () -> Void) {
        saveGState()
        setShadow(offset: CGSize(width: right, height: -down), blur: blur, color: shadow)
        draw()
        restoreGState()
    }

    func fill(_ path: CGPath, _ color: CGColor) {
        saveGState()
        addPath(path)
        setFillColor(color)
        fillPath()
        restoreGState()
    }

    /// Fills the path with a radial gradient that starts as a point in `from` and grows to the `radius`.
    func fill(_ path: CGPath, radial stops: [(at: Double, color: CGColor)], from center: CGPoint, radius: CGFloat) {
        let gradient = CGGradient(
            colorsSpace: sRGB,
            colors: stops.map(\.color) as CFArray,
            locations: stops.map { CGFloat($0.at) }
        )!
        saveGState()
        addPath(path)
        clip()
        drawRadialGradient(
            gradient,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: radius,
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
        restoreGState()
    }

    /// Fills the path with a linear gradient that runs from `from` to `to`.
    func fill(_ path: CGPath, linear stops: [(at: Double, color: CGColor)], from start: CGPoint, to end: CGPoint) {
        let gradient = CGGradient(
            colorsSpace: sRGB,
            colors: stops.map(\.color) as CFArray,
            locations: stops.map { CGFloat($0.at) }
        )!
        saveGState()
        addPath(path)
        clip()
        drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        restoreGState()
    }

    /// `cap` round makes lines end in a dot instead of a flat cut, as fine stems and threads should.
    func stroke(_ path: CGPath, _ color: CGColor, width: CGFloat, cap: CGLineCap = .butt) {
        saveGState()
        addPath(path)
        setStrokeColor(color)
        setLineWidth(width)
        setLineCap(cap)
        setLineJoin(.round)
        strokePath()
        restoreGState()
    }

    /// A soft disc that fades out towards its edge: highlights, spots and shading.
    /// `squash` and `rotation` turn the disc into a soft streak.
    func glow(_ hex: UInt32, _ alpha: Double, at center: CGPoint, radius: CGFloat, squash: CGFloat = 1, rotation: CGFloat = 0) {
        let gradient = CGGradient(
            colorsSpace: sRGB,
            colors: [color(hex, alpha), color(hex, 0)] as CFArray,
            locations: [0, 1]
        )!
        saveGState()
        translateBy(x: center.x, y: center.y)
        rotate(by: rotation)
        scaleBy(x: 1, y: squash)
        drawRadialGradient(gradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: radius, options: [])
        restoreGState()
    }

    /// Draws an image the same way round as it is in the file.
    func drawUpright(_ image: CGImage, in rect: CGRect) {
        saveGState()
        translateBy(x: 0, y: rect.midY * 2)
        scaleBy(x: 1, y: -1)
        draw(image, in: rect)
        restoreGState()
    }
}

/// The light comes from the top-left in every image; this adds the matching overall shading.
func shade(_ ctx: CGContext, center: CGPoint, radius: CGFloat, strength: Double) {
    ctx.saveGState()
    ctx.setBlendMode(.sourceAtop)
    ctx.glow(0xFFFFFF, 0.18 * strength, at: center + xy(-radius * 0.5, -radius * 0.5), radius: radius * 1.6)
    ctx.glow(0x000000, 0.16 * strength, at: center + xy(radius * 0.55, radius * 0.55), radius: radius * 1.5)
    ctx.restoreGState()
}

/// Makes a flat pile look like a mound: the crest that faces the light is brighter,
/// the slope turns away from the viewer towards the edge, and most of all on the side away from the light.
/// Only what has already been drawn is affected.
func moundShading(_ ctx: CGContext, center: CGPoint, radius: CGFloat, strength: Double) {
    let disc = circle(center: center, radius: radius)
    let away = center + xy(-radius * 0.45, -radius * 0.45)
    ctx.saveGState()
    ctx.setBlendMode(.sourceAtop)
    ctx.fill(disc, radial: [stop(0.8, 0x000000, 0), stop(1, 0x000000, 0.1 * strength)], from: center, radius: radius)
    ctx.fill(disc, radial: [stop(0.3, 0x000000, 0), stop(0.75, 0x000000, 0.08 * strength), stop(1, 0x000000, 0.24 * strength)], from: away, radius: radius * 1.64)
    ctx.glow(0xFFFFFF, 0.2 * strength, at: center + xy(-radius * 0.22, -radius * 0.22), radius: radius * 0.7)
    ctx.restoreGState()
}

// MARK: - Plate

/// A plate seen from above: a flat rim around a shallow well. Every dish that is served on a plate uses the same one.
struct Plate {
    static let radius: CGFloat = 486
    /// The food lies inside this radius.
    static let wellRadius: CGFloat = 392

    let path: CGPath
    let well: CGPath

    init() {
        path = circle(center: Canvas.center, radius: Self.radius)
        well = circle(center: Canvas.center, radius: Self.wellRadius)
    }

    func draw(_ ctx: CGContext) {
        let centre = Canvas.center
        let radius = Self.radius
        ctx.withShadow(right: 0, down: 16, blur: 30, color(0x1B0A02, 0.3)) { ctx.fill(path, color(0xF4F0E6)) }
        ctx.fill(path, radial: [
            stop(0, 0xFFFFFF), stop(0.7, 0xFAF8F2), stop(0.79, 0xF2EEE5), stop(0.825, 0xDAD3C4),
            stop(0.862, 0xE7E2D7), stop(0.9, 0xFBF9F4), stop(0.975, 0xF2EDE3), stop(1, 0xD8D1C2),
        ], from: centre, radius: radius)
        ctx.clipped(to: well) {
            // The well is a shallow bowl. Its wall on the side of the light faces away from it and is in shadow; the opposite one is lit.
            let away = centre + xy(70, 70)
            ctx.fill(well, radial: [stop(0, 0x000000, 0), stop(0.8, 0x000000, 0), stop(0.96, 0x000000, 0.16), stop(1, 0x000000, 0.2)], from: away, radius: 500)
            let lit = centre + xy(-70, -70)
            ctx.fill(well, radial: [stop(0.55, 0xFFFFFF, 0), stop(0.585, 0xFFFFFF, 0.4), stop(0.62, 0xFFFFFF, 0)], from: lit, radius: 500)
        }
        // A thin line along the rim, and the edge of the plate.
        ctx.stroke(circle(center: centre, radius: radius * 0.93), color(0xB5BFC8, 0.4), width: 3)
        ctx.fill(path, radial: [stop(0.988, 0xC5BDAE, 0), stop(1, 0xC5BDAE, 0.6)], from: centre, radius: radius)
        shade(ctx, center: centre, radius: radius, strength: 1)
    }
}

// MARK: - Shapes

/// Connects the points with one smooth curve (Catmull-Rom, converted to Bézier segments).
func smoothPath(_ points: [CGPoint], closed: Bool) -> CGMutablePath {
    let path = CGMutablePath()
    let count = points.count
    path.move(to: points[0])
    let segments = closed ? count : count - 1
    for index in 0..<segments {
        let current = points[index]
        let next = points[(index + 1) % count]
        let previous = points[closed ? (index - 1 + count) % count : max(index - 1, 0)]
        let afterNext = points[closed ? (index + 2) % count : min(index + 2, count - 1)]
        path.addCurve(
            to: next,
            control1: current + (next - previous) / 6,
            control2: next - (afterNext - current) / 6
        )
    }
    if closed { path.closeSubpath() }
    return path
}

/// A polygon whose corners are rounded off.
func roundedPolygon(_ corners: [CGPoint], radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let count = corners.count
    for index in 0..<count {
        let previous = corners[(index - 1 + count) % count]
        let corner = corners[index]
        let next = corners[(index + 1) % count]
        let towardsPrevious = (previous - corner) / distance(corner, previous) * radius
        let towardsNext = (next - corner) / distance(corner, next) * radius
        if index == 0 { path.move(to: corner + towardsPrevious) } else { path.addLine(to: corner + towardsPrevious) }
        path.addQuadCurve(to: corner + towardsNext, control: corner)
    }
    path.closeSubpath()
    return path
}

func line(_ from: CGPoint, _ to: CGPoint) -> CGPath {
    let path = CGMutablePath()
    path.move(to: from)
    path.addLine(to: to)
    return path
}

func circle(center: CGPoint, radius: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2), transform: nil)
}

/// Builds a path with a transform applied. CoreGraphics takes transforms as a raw pointer,
/// so this is the Swift-friendly way to pass one.
private func transformedPath(by transform: CGAffineTransform, _ make: (UnsafePointer<CGAffineTransform>?) -> CGPath) -> CGPath {
    withUnsafePointer(to: transform, make)
}

/// An oval around `center`, turned by `angle`.
func oval(center: CGPoint, width: CGFloat, height: CGFloat, angle: CGFloat = 0) -> CGPath {
    let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
    let placement = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: angle)
    return transformedPath(by: placement) { CGPath(ellipseIn: rect, transform: $0) }
}

/// Points of a disc whose outline gently varies with the angle, so it never looks machine-made.
func blobOutline(center: CGPoint, radius: CGFloat, roughness: Double, waves: Int, samples: Int, seed: UInt64) -> [CGPoint] {
    var rng = SplitMix64(seed: seed)
    // Each wave bends the outline with its own strength and starting angle.
    // Long waves are damped, otherwise the disc turns into a blob.
    var amplitudes: [Double] = []
    var phases: [Double] = []
    for wave in 0..<waves {
        let damping = 0.35 + 0.65 * Double(wave) / Double(max(waves - 1, 1))
        amplitudes.append(roughness * damping * rng.double(0.3...1))
        phases.append(Double(rng.angle()))
    }
    var points: [CGPoint] = []
    for index in 0..<samples {
        let angle = CGFloat(index) / CGFloat(samples) * 2 * .pi
        var variation = 0.0
        for wave in 0..<waves {
            variation += amplitudes[wave] * sin(Double(wave + 2) * Double(angle) + phases[wave])
        }
        let distance = radius * CGFloat(1 + variation)
        points.append(center + CGPoint(x: distance * cos(angle), y: distance * sin(angle)))
    }
    return points
}

func blob(center: CGPoint, radius: CGFloat, roughness: Double, waves: Int, samples: Int = 96, seed: UInt64) -> CGPath {
    smoothPath(
        blobOutline(center: center, radius: radius, roughness: roughness, waves: waves, samples: samples, seed: seed),
        closed: true
    )
}

/// Points of a leaf-like outline with `lobes` rounded points around it.
func lobedOutline(center: CGPoint, radius: CGFloat, lobes: Int, depth: CGFloat, samples: Int = 72) -> [CGPoint] {
    (0..<samples).map { index in
        let angle = CGFloat(index) / CGFloat(samples) * 2 * .pi
        let lobe = pow(cos(CGFloat(lobes) * angle) * 0.5 + 0.5, 0.8)
        let distance = radius * (1 - depth + depth * lobe)
        return center + xy(distance * cos(angle), distance * sin(angle))
    }
}

// MARK: - Dishes

/// Where a dish sits on the canvas and how far its toppings reach. Every asset of one dish shares it.
struct DishGeometry {
    let center: CGPoint
    /// Half the size of the whole dish; the overall lighting is scaled to it.
    let radius: CGFloat
    /// Toppings are placed within this radius of the centre...
    let toppingRadius: CGFloat
    /// ...and cut off along this outline.
    let toppingClip: CGPath
}

/// One piece of a topping on a dish.
struct Piece {
    let center: CGPoint
    let angle: CGFloat
    /// How far the piece keeps from its neighbours.
    let size: CGFloat
    let seed: UInt64
}

/// One kind of topping: how to draw a single piece, and how much room it takes.
struct Ingredient {
    let name: String
    /// Width and height of one piece in canvas units, before it is turned.
    let size: CGSize
    /// How far pieces keep from each other.
    let footprint: CGFloat
    /// Draws one piece in the middle of the current coordinate system. `seed` picks its random details.
    let draw: (CGContext, UInt64) -> Void
}

/// The shadow a piece throws on what lies underneath.
struct Shadow {
    var right: CGFloat = 3
    var down: CGFloat = 6
    var blur: CGFloat = 7
    var alpha: Double = 0.34

    static let none = Shadow(right: 0, down: 0, blur: 0, alpha: 0)
    static let soft = Shadow(right: 3, down: 5, blur: 8, alpha: 0.26)
}

// MARK: - Rendering pieces

/// Draws one piece on its own, twice as large as needed, so that it stays crisp when it is turned and shrunk.
private func renderPiece(_ ingredient: Ingredient, seed: UInt64, scale: CGFloat = 2) -> CGImage {
    let margin: CGFloat = 3
    let width = ingredient.size.width + margin * 2
    let height = ingredient.size.height + margin * 2
    let ctx = Canvas(width: width * scale, height: height * scale).context
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: width / 2, y: height / 2)
    ingredient.draw(ctx, seed)
    return ctx.makeImage()!
}

/// Puts one piece on the drawing: at `center`, turned by `angle`, grown or shrunk by `scale`, with a shadow underneath.
func stamp(_ ctx: CGContext, _ ingredient: Ingredient, at center: CGPoint, angle: CGFloat, scale: CGFloat = 1, seed: UInt64, shadow: Shadow = Shadow()) {
    let image = renderPiece(ingredient, seed: seed)
    let margin: CGFloat = 3
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y)
    ctx.rotate(by: angle)
    ctx.scaleBy(x: scale, y: scale)
    let rect = CGRect(
        x: -ingredient.size.width / 2 - margin,
        y: -ingredient.size.height / 2 - margin,
        width: ingredient.size.width + margin * 2,
        height: ingredient.size.height + margin * 2
    )
    ctx.withShadow(right: shadow.right, down: shadow.down, blur: shadow.blur, color(0x2A0802, shadow.alpha)) {
        ctx.drawUpright(image, in: rect)
    }
    ctx.restoreGState()
}

/// Puts a scattered piece on the drawing.
func stamp(_ ctx: CGContext, _ ingredient: Ingredient, _ piece: Piece, shadow: Shadow = Shadow()) {
    stamp(ctx, ingredient, at: piece.center, angle: piece.angle, scale: piece.size / ingredient.footprint, seed: piece.seed, shadow: shadow)
}

/// A picture on a small canvas, centred, for the list of ingredients. `draw` works from the middle.
func sprite(width: CGFloat, height: CGFloat, _ draw: (CGContext) -> Void) -> CGImage {
    let ctx = Canvas(width: width, height: height).context
    ctx.translateBy(x: width / 2, y: height / 2)
    draw(ctx)
    shade(ctx, center: xy(width / 2, height / 2), radius: max(width, height) * 0.7, strength: 0.8)
    return ctx.makeImage()!
}

/// One piece on its own, for the list of ingredients.
func sprite(_ ingredient: Ingredient, seed: UInt64, margin: CGFloat = 18) -> CGImage {
    sprite(width: ingredient.size.width + margin * 2, height: ingredient.size.height + margin * 2) { ctx in
        ingredient.draw(ctx, seed)
    }
}

// MARK: - Placing and layering

/// Spreads pieces of an ingredient over the dish. They keep away from each other
/// and, more loosely, from the toppings underneath.
/// `mound` above zero piles them up: what lies on top in the middle is drawn that much bigger than what lies at the edge.
func scatter(_ ingredient: Ingredient, count: Int, seed: UInt64, scale: ClosedRange<CGFloat> = 1...1, in dish: DishGeometry, room: CGFloat = 1, below: [Piece] = [], mound: CGFloat = 0) -> [Piece] {
    var rng = SplitMix64(seed: seed)
    var pieces: [Piece] = []
    for _ in 0..<count {
        let pieceSize = ingredient.footprint * rng.unit(scale)
        var best = dish.center
        var bestCrowding = CGFloat.greatestFiniteMagnitude
        for _ in 0..<60 {
            let candidate = rng.point(in: dish.center, radius: dish.toppingRadius - pieceSize * 0.6)
            var crowding: CGFloat = 0
            for other in pieces { crowding += max(0, (pieceSize + other.size) * room - distance(candidate, other.center)) }
            for other in below { crowding += 0.3 * max(0, (pieceSize * room + other.size) * 0.8 - distance(candidate, other.center)) }
            if crowding < bestCrowding {
                bestCrowding = crowding
                best = candidate
            }
            if crowding == 0 { break }
        }
        // Seen from above, what lies higher on a mound looks bigger.
        let height = 1 + mound * (1 - 2 * distance(best, dish.center) / dish.toppingRadius)
        pieces.append(Piece(center: best, angle: rng.angle(), size: pieceSize * height, seed: rng.next()))
    }
    return pieces
}

extension DishGeometry {
    /// One ingredient as a full-canvas layer: only its pieces, transparent everywhere else, cut off at the edge of the dish.
    /// `mound` above zero lights and shades the pieces as if they lay on a dome; it is the strength of the effect.
    func layer(_ pieces: [Piece], of ingredient: Ingredient, shadow: Shadow = Shadow(), mound: Double = 0) -> CGImage {
        layer(mound: mound) { ctx in
            for piece in pieces { stamp(ctx, ingredient, piece, shadow: shadow) }
        }
    }

    /// A layer that is drawn straight onto the canvas, like a dressing.
    func layer(mound: Double = 0, _ draw: (CGContext) -> Void) -> CGImage {
        let ctx = Canvas().context
        ctx.clipped(to: toppingClip) { draw(ctx) }
        if mound > 0 { moundShading(ctx, center: center, radius: toppingRadius, strength: mound) }
        shade(ctx, center: center, radius: radius, strength: 0.6)
        return ctx.makeImage()!
    }
}

/// Puts layers on top of each other, bottom first. `only` cuts the result back to a part of the canvas,
/// `then` runs last, for the finishing touches.
func stack(_ layers: [CGImage], only rect: CGRect? = nil, then extra: ((CGContext) -> Void)? = nil) -> CGImage {
    let ctx = Canvas().context
    let canvas = CGRect(x: 0, y: 0, width: Canvas.size, height: Canvas.size)
    let draw = {
        for layer in layers { ctx.drawUpright(layer, in: canvas) }
        extra?(ctx)
    }
    if let rect {
        ctx.clipped(to: CGPath(rect: rect, transform: nil), draw)
    } else {
        draw()
    }
    return ctx.makeImage()!
}

/// Draws the image into the cell, as large as fits and centred.
private func fit(_ image: CGImage, in cell: CGRect, on ctx: CGContext) {
    let scale = min(cell.width / CGFloat(image.width), cell.height / CGFloat(image.height))
    let width = CGFloat(image.width) * scale
    let height = CGFloat(image.height) * scale
    ctx.drawUpright(image, in: CGRect(x: cell.midX - width / 2, y: cell.midY - height / 2, width: width, height: height))
}

/// The whole set of one dish on a picture: large images in a row on top, small ones in rows of eight below.
func overview(large: [CGImage], small: [CGImage]) -> CGImage {
    let width: CGFloat = 2048
    let largeHeight: CGFloat = 768
    let cell: CGFloat = 256
    let rows = max(1, (small.count + 7) / 8)
    let height = largeHeight + cell * CGFloat(rows)
    let ctx = Canvas(width: width, height: height).context
    ctx.fill(CGPath(rect: CGRect(x: 0, y: 0, width: width, height: height), transform: nil), color(0xEDE8DF))
    let largeWidth = width / CGFloat(max(large.count, 1))
    for (index, image) in large.enumerated() {
        fit(image, in: CGRect(x: CGFloat(index) * largeWidth, y: 0, width: largeWidth, height: largeHeight), on: ctx)
    }
    for (index, image) in small.enumerated() {
        fit(image, in: CGRect(x: cell * CGFloat(index % 8), y: largeHeight + cell * CGFloat(index / 8), width: cell, height: cell), on: ctx)
    }
    return ctx.makeImage()!
}
