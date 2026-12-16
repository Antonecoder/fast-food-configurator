import CoreGraphics
import Foundation

/// The geometry that every pizza asset agrees on: one pizza, always at the same place on the canvas.
struct PizzaGeometry {
    static let radius: CGFloat = 470
    /// The sauce and the toppings reach this far; the crust is the ring between it and `radius`.
    static let fillingRadius: CGFloat = 414
    /// The half pizza is the part of the pizza above this line.
    static let cutLine = Canvas.center.y

    let dish: DishGeometry
    let crust: CGPath
    let filling: CGPath
    private let crustOutline: [CGPoint]

    init() {
        crustOutline = blobOutline(center: Canvas.center, radius: Self.radius, roughness: 0.009, waves: 6, samples: 128, seed: 11)
        crust = smoothPath(crustOutline, closed: true)
        // The sauce follows the outline of the crust, so the rim has the same width all the way round.
        let shrink = Self.fillingRadius / Self.radius
        filling = smoothPath(crustOutline.map { Canvas.center + ($0 - Canvas.center) * shrink }, closed: true)
        dish = DishGeometry(center: Canvas.center, radius: Self.radius, toppingRadius: Self.fillingRadius, toppingClip: filling)
    }

    /// The top half of the pizza: the outline from one end of the cut to the other, closed along the cut.
    var topHalf: CGPath {
        let upperSide = Array(crustOutline[(crustOutline.count / 2)...]) + [crustOutline[0]]
        let path = smoothPath(upperSide, closed: false)
        path.closeSubpath()
        return path
    }
}

// MARK: - Bases

/// The pizza lying on the table. `shape` is the whole pizza or half of it; the shadow goes underneath.
func drawPizzaShadow(_ ctx: CGContext, shape: CGPath) {
    ctx.withShadow(right: 0, down: 16, blur: 30, color(0x1B0A02, 0.34)) {
        ctx.fill(shape, color(0xD98D3B))
    }
}

/// Dough and tomato sauce, without any toppings.
func drawPizza(_ ctx: CGContext, _ geometry: PizzaGeometry) {
    let center = Canvas.center
    let radius = PizzaGeometry.radius
    let fillingRadius = PizzaGeometry.fillingRadius

    // Dough: golden on the inside, toasted towards the rim.
    ctx.fill(geometry.crust, radial: [stop(0, 0xEEB45D), stop(0.86, 0xE7A64E), stop(0.94, 0xD5893A), stop(1, 0xB7691F)], from: center, radius: radius)
    var rng = SplitMix64(seed: 101)
    ctx.clipped(to: geometry.crust) {
        // The rim rises from the base and is rounded: darker at its foot, light on its crest.
        ctx.fill(geometry.crust, radial: [stop(0.881, 0xA85E1C, 0.3), stop(0.905, 0xA85E1C, 0)], from: center, radius: radius)
        ctx.fill(geometry.crust, radial: [stop(0.9, 0xFFE3A6, 0), stop(0.928, 0xFFE3A6, 0.35), stop(0.962, 0xFFE3A6, 0)], from: center, radius: radius)
        ctx.fill(geometry.crust, radial: [stop(0.972, 0x8F4A12, 0), stop(1, 0x8F4A12, 0.5)], from: center, radius: radius)
        // The rim bakes unevenly.
        for _ in 0..<10 {
            let direction = rng.angle()
            let spot = rng.point(in: center, from: radius * 0.92, to: radius * 0.98)
            ctx.glow(0xC9782A, rng.double(0.1...0.2), at: spot, radius: rng.unit(40...80), squash: rng.unit(0.6...1), rotation: direction + .pi / 2)
        }
        for _ in 0..<8 {
            let direction = rng.angle()
            let spot = rng.point(in: center, from: radius * 0.92, to: radius * 0.98)
            ctx.glow(0xFFDE9C, rng.double(0.1...0.2), at: spot, radius: rng.unit(30...60), squash: rng.unit(0.6...1), rotation: direction + .pi / 2)
        }
        // Baked spots, and a few specks charred in the hottest places.
        for _ in 0..<70 {
            let direction = rng.angle()
            let spot = rng.point(in: center, from: radius * 0.9, to: radius * 0.985)
            ctx.glow(0x9C4D12, rng.double(0.14...0.38), at: spot, radius: rng.unit(5...16), squash: rng.unit(0.6...1), rotation: direction + .pi / 2)
        }
        for _ in 0..<16 {
            let spot = rng.point(in: center, from: radius * 0.95, to: radius * 0.99)
            ctx.glow(0x5E2A08, rng.double(0.3...0.5), at: spot, radius: rng.unit(2.5...5))
        }
        // Specks of flour.
        for _ in 0..<24 {
            let spot = rng.point(in: center, from: radius * 0.89, to: radius * 0.99)
            ctx.glow(0xFFEBC0, rng.double(0.1...0.22), at: spot, radius: rng.unit(2...5))
        }
    }

    // Tomato sauce
    ctx.fill(geometry.filling, radial: [stop(0, 0xE2572F), stop(0.7, 0xD2462A), stop(1, 0xAD3119)], from: center, radius: fillingRadius)
    ctx.clipped(to: geometry.filling) {
        var rng = SplitMix64(seed: 202)
        // Crushed tomatoes: lighter and darker pieces.
        for _ in 0..<90 {
            let direction = rng.angle()
            ctx.glow(0x8E2512, rng.double(0.07...0.18), at: rng.point(in: center, radius: fillingRadius), radius: rng.unit(8...24), squash: rng.unit(0.5...1), rotation: direction)
        }
        for _ in 0..<60 {
            ctx.glow(0xF57A55, rng.double(0.07...0.16), at: rng.point(in: center, radius: fillingRadius), radius: rng.unit(6...18))
        }
        for _ in 0..<14 {
            ctx.glow(0x6E1808, rng.double(0.12...0.24), at: rng.point(in: center, radius: fillingRadius * 0.95), radius: rng.unit(14...30))
        }
        // The crust throws a thin shadow onto the sauce.
        ctx.fill(geometry.filling, radial: [stop(0.8, 0x4A0F04, 0), stop(1, 0x4A0F04, 0.36)], from: center, radius: fillingRadius)
    }

    shade(ctx, center: center, radius: radius, strength: 1)
}

/// Half a pizza: the same pizza, cut along the line through its centre.
func drawHalfPizza(_ ctx: CGContext, _ geometry: PizzaGeometry) {
    let aboveCut = CGPath(rect: CGRect(x: 0, y: 0, width: Canvas.size, height: PizzaGeometry.cutLine), transform: nil)
    ctx.clipped(to: aboveCut) {
        drawPizza(ctx, geometry)
        // The cut shows what the pizza is made of: the pale inside of the dough in the crust, a dark line of sauce elsewhere.
        let dough = CGRect(x: 0, y: PizzaGeometry.cutLine - 5, width: Canvas.size, height: 5)
        let sauce = CGRect(x: 0, y: PizzaGeometry.cutLine - 3, width: Canvas.size, height: 3)
        ctx.clipped(to: geometry.filling) { ctx.fill(CGPath(rect: sauce, transform: nil), color(0x8E2512)) }
        // The crust is the ring between the two outlines, so the dough strip is cut out of it with the even-odd rule.
        let ring = CGMutablePath()
        ring.addPath(geometry.crust)
        ring.addPath(geometry.filling)
        ctx.saveGState()
        ctx.addPath(ring)
        ctx.clip(using: .evenOdd)
        ctx.fill(CGPath(rect: dough, transform: nil), color(0xF3D8A2))
        ctx.restoreGState()
    }
}

/// A soft darkening along the cut, so that the half does not look like a picture cut in two.
func shadeCutEdge(_ ctx: CGContext, _ geometry: PizzaGeometry) {
    let band = CGRect(x: 0, y: PizzaGeometry.cutLine - 14, width: Canvas.size, height: 14)
    let gradient = CGGradient(colorsSpace: sRGB, colors: [color(0x000000, 0), color(0x000000, 0.22)] as CFArray, locations: [0, 1])!
    ctx.saveGState()
    ctx.addPath(geometry.topHalf)
    ctx.clip()
    ctx.clipped(to: CGPath(rect: band, transform: nil)) {
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: band.minY), end: CGPoint(x: 0, y: band.maxY), options: [])
    }
    ctx.restoreGState()
}

// MARK: - Toppings

/// Melted cheese: a wavy sheet with pale patches of mozzarella, stretched strands and browned bubbles.
func drawCheese(_ ctx: CGContext) {
    let center = Canvas.center
    let radius = PizzaGeometry.fillingRadius * 0.96
    let cheese = blob(center: center, radius: radius, roughness: 0.045, waves: 9, samples: 160, seed: 77)
    ctx.withShadow(right: 0, down: 4, blur: 6, color(0x5A1A05, 0.3)) { ctx.fill(cheese, color(0xFBC24F)) }
    ctx.clipped(to: cheese) {
        ctx.fill(cheese, radial: [stop(0, 0xFFD870), stop(0.7, 0xFBC350), stop(1, 0xF0A83A)], from: center, radius: radius)
        var rng = SplitMix64(seed: 303)
        // Where the cheese lies thin, the warm sauce underneath shows through.
        for _ in 0..<30 {
            let direction = rng.angle()
            ctx.glow(0xF29A2E, rng.double(0.18...0.36), at: rng.point(in: center, radius: radius * 0.94), radius: rng.unit(28...64), squash: rng.unit(0.6...1), rotation: direction)
        }
        // Pale patches of mozzarella, and short strands where it has stretched.
        for _ in 0..<36 {
            let direction = rng.angle()
            ctx.glow(0xFFF3C0, rng.double(0.3...0.6), at: rng.point(in: center, radius: radius * 0.93), radius: rng.unit(26...70), squash: rng.unit(0.45...0.9), rotation: direction)
        }
        for _ in 0..<40 {
            let direction = rng.angle()
            ctx.glow(0xFFF8D6, rng.double(0.18...0.32), at: rng.point(in: center, radius: radius * 0.9), radius: rng.unit(16...40), squash: rng.unit(0.22...0.38), rotation: direction)
        }
        // Bubbles that browned in the oven.
        for _ in 0..<34 {
            let spot = rng.point(in: center, from: radius * 0.25, to: radius * 0.99)
            ctx.glow(0xC86E1C, rng.double(0.15...0.35), at: spot, radius: rng.unit(6...18), squash: rng.unit(0.7...1), rotation: rng.angle())
        }
        for _ in 0..<14 {
            let spot = rng.point(in: center, from: radius * 0.5, to: radius * 0.97)
            ctx.glow(0xA5540F, rng.double(0.25...0.45), at: spot, radius: rng.unit(3...7))
        }
        // A thin darker edge gives the cheese its thickness.
        ctx.fill(cheese, radial: [stop(0.94, 0xB85E12, 0), stop(1, 0xB85E12, 0.3)], from: center, radius: radius)
    }
}

/// A small patch of melted cheese, for the list of ingredients.
func drawCheesePiece(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let size: CGFloat = 70
    // Melted cheese does not hold a shape: a few long waves give it slow, flowing lobes.
    let body = blob(center: .zero, radius: size, roughness: 0.14, waves: 3, samples: 64, seed: seed)
    ctx.fill(body, color(0xFBC24F))
    ctx.clipped(to: body) {
        ctx.fill(body, radial: [stop(0, 0xFFDA78), stop(0.7, 0xFAC04E), stop(1, 0xEFA83A)], from: .zero, radius: size * 1.1)
        // Where the cheese has stretched, it shows as pale strands.
        ctx.setStrokeColor(color(0xFFF7D2, 0.5))
        ctx.setLineWidth(2.2)
        ctx.setLineCap(.round)
        for _ in 0..<9 {
            let start = rng.point(in: .zero, radius: size * 0.7)
            let direction = rng.angle()
            let length = size * rng.unit(0.3...0.6)
            let half = CGPoint(x: cos(direction) * length / 2, y: sin(direction) * length / 2)
            let sideways = length * rng.unit(-0.25...0.25)
            let bend = start + half + CGPoint(x: cos(direction + .pi / 2) * sideways, y: sin(direction + .pi / 2) * sideways)
            let end = start + CGPoint(x: cos(direction) * length, y: sin(direction) * length)
            ctx.move(to: start)
            ctx.addQuadCurve(to: end, control: bend)
        }
        ctx.strokePath()
        // Glossy where the light hits it, browned in a few spots.
        ctx.glow(0xFFFFFF, 0.3, at: xy(-size * 0.3, -size * 0.35), radius: size * 0.55, squash: 0.45, rotation: -0.6)
        ctx.glow(0xFFFFFF, 0.45, at: xy(-size * 0.38, -size * 0.42), radius: size * 0.16, squash: 0.6, rotation: -0.6)
        for _ in 0..<3 {
            let spot = rng.point(in: .zero, radius: size * 0.6)
            let spotSize = size * rng.unit(0.06...0.11)
            ctx.glow(0xA5540F, rng.double(0.25...0.45), at: spot, radius: spotSize)
        }
    }
}

/// A slice of roast beef seen from the cut side: seared at the edge, pink towards the middle, juicy in the centre.
func drawBeefSlice(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let radius: CGFloat = 50
    // The slice is a little wider than it is tall.
    ctx.saveGState()
    ctx.scaleBy(x: 1, y: 0.86)
    let slice = blob(center: .zero, radius: radius, roughness: 0.045, waves: 4, samples: 48, seed: seed)
    // Doneness from the outside in: crust, done, pink, rare.
    ctx.fill(slice, radial: [
        stop(0, 0xAE383A), stop(0.2, 0xBB4947), stop(0.46, 0xD36F69), stop(0.68, 0xD88A80),
        stop(0.8, 0xBC8B70), stop(0.89, 0x9C6848), stop(0.955, 0x723E1E), stop(1, 0x502810),
    ], from: .zero, radius: radius)
    ctx.clipped(to: slice) {
        // The grain of the meat runs one way across the slice.
        let lean = rng.unit(-0.3...0.3)
        let grain = CGMutablePath()
        for index in -5...5 {
            let y = CGFloat(index) * 7.5
            grain.move(to: xy(-radius * 1.1, y - lean * radius * 1.1))
            grain.addQuadCurve(to: xy(radius * 1.1, y + lean * radius * 1.1), control: xy(0, y + rng.unit(-4...4)))
        }
        ctx.stroke(grain, color(0xF6C4B8, 0.3), width: 1.4)
        // Marbling: thin streaks of fat.
        for _ in 0..<3 {
            let start = xy(rng.unit(-28...28), rng.unit(-22...22))
            let length = rng.unit(14...30)
            let direction = rng.angle()
            let end = start + xy(cos(direction) * length, sin(direction) * length)
            ctx.stroke(line(start, end), color(0xFBEAE2, 0.5), width: 1.6)
        }
        // The crust is not evenly browned.
        for _ in 0..<6 {
            let direction = rng.angle()
            ctx.glow(0x4A2410, rng.double(0.15...0.3), at: xy(cos(direction) * radius * 0.9, sin(direction) * radius * 0.9), radius: rng.unit(8...16))
        }
        // Juices make the cut face glossy.
        ctx.glow(0xFFFFFF, 0.22, at: xy(-16, -16), radius: 26, squash: 0.7, rotation: -0.6)
        ctx.glow(0xFFFFFF, 0.35, at: xy(-20, -20), radius: 7, squash: 0.7, rotation: -0.6)
    }
    ctx.restoreGState()
}

/// A slice of pepperoni, seen from above.
func drawPepperoni(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let r: CGFloat = 56
    let body = blob(center: .zero, radius: r, roughness: 0.012, waves: 4, samples: 48, seed: seed)
    ctx.fill(body, color(0xC93A24))
    ctx.clipped(to: body) {
        // The edge of a pepperoni slice curls up and fries, so it ends in a thin dark rim.
        ctx.fill(body, radial: [stop(0, 0xDD4B31), stop(0.78, 0xD03D27), stop(0.9, 0xC43320), stop(0.945, 0x8E2113), stop(1, 0x7A1B0F)], from: .zero, radius: r)
        // Flecks of fat, and some darker marbling.
        for _ in 0..<16 {
            let direction = rng.angle()
            ctx.glow(0xF6A78F, rng.double(0.25...0.5), at: rng.point(in: .zero, radius: r * 0.82), radius: rng.unit(2.5...6.5), squash: rng.unit(0.6...1), rotation: direction)
        }
        for _ in 0..<8 {
            ctx.glow(0xFBE0D2, rng.double(0.2...0.35), at: rng.point(in: .zero, radius: r * 0.8), radius: rng.unit(1.5...3.5))
        }
        for _ in 0..<6 {
            ctx.glow(0x861E0F, rng.double(0.15...0.3), at: rng.point(in: .zero, radius: r * 0.8), radius: rng.unit(4...8))
        }
        ctx.glow(0xFFFFFF, 0.14, at: xy(-0.4, -0.45) * r, radius: 0.6 * r)
        ctx.glow(0x500A04, 0.18, at: xy(0.5, 0.55) * r, radius: 0.7 * r)
    }
}

/// One seed cavity, as in a slice of tomato or cucumber: a pale fan from the core outwards, with seeds in it.
func drawSeedFan(_ ctx: CGContext, center: CGPoint, radius: CGFloat, middle: CGFloat, seed: UInt64, flesh: (near: UInt32, far: UInt32), seedColour: UInt32, seedEdge: UInt32) {
    var rng = SplitMix64(seed: seed)
    let span = rng.unit(0.95...1.2)
    let reach = radius * rng.unit(0.74...0.84)
    let core = center + xy(cos(middle), sin(middle)) * (radius * 0.2)

    var points = [core]
    for step in 0...8 {
        let direction = middle - span / 2 + span * CGFloat(step) / 8
        points.append(center + xy(cos(direction), sin(direction)) * reach)
    }
    let cavity = smoothPath(points, closed: true)
    ctx.fill(cavity, radial: [stop(0, flesh.near), stop(1, flesh.far)], from: center, radius: reach)

    // Seeds are drawn for a slice of radius 68 and scale with the slice.
    let proportion = radius / 68
    for index in 0..<4 {
        let direction = middle + (CGFloat(index) - 1.5) * span / 4.6
        let howFar = radius * 0.2 + (reach - radius * 0.2) * rng.unit(0.5...0.9)
        let middleOfSeed = center + xy(cos(direction), sin(direction)) * howFar
        let seedShape = oval(center: middleOfSeed, width: 6.4 * proportion, height: 10 * proportion, angle: direction + .pi / 2)
        ctx.fill(seedShape, color(seedColour))
        ctx.stroke(seedShape, color(seedEdge, 0.9), width: max(1.2 * proportion, 0.9))
    }
}

/// A slice of tomato, seen from above.
func drawTomato(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let r: CGFloat = 68
    let body = blob(center: .zero, radius: r, roughness: 0.01, waves: 4, samples: 48, seed: seed)
    ctx.fill(body, color(0xD02F27))
    ctx.clipped(to: body) {
        // The outermost band is the skin.
        ctx.fill(body, radial: [stop(0, 0xF06A55), stop(0.86, 0xE4463A), stop(0.94, 0xC42A21), stop(1, 0xA01C15)], from: .zero, radius: r)
        // Three seed cavities around the core.
        let turn = rng.angle()
        for index in 0..<3 {
            drawSeedFan(ctx, center: .zero, radius: r, middle: turn + CGFloat(index) * 2 * .pi / 3 + rng.unit(-0.12...0.12), seed: rng.next(), flesh: (near: 0xFBC4B5, far: 0xF59483), seedColour: 0xF9E7A2, seedEdge: 0xD6B04F)
        }
        ctx.glow(0xF78F7B, 0.9, at: .zero, radius: r * 0.22)
        ctx.glow(0xFFC9BC, 0.3, at: xy(-0.4, -0.45) * r, radius: 0.8 * r)
        ctx.glow(0x6E0D07, 0.22, at: xy(0.5, 0.55) * r, radius: 0.75 * r)
    }
}

/// A chunk of pineapple: a wedge with three rounded corners.
func drawPineapple(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let size: CGFloat = 36
    let turn = rng.angle()
    var corners: [CGPoint] = []
    for index in 0..<3 {
        let direction = turn + CGFloat(index) * 2 * .pi / 3 + rng.unit(-0.15...0.15)
        let reach = size * rng.unit(0.85...1.1)
        corners.append(xy(cos(direction), sin(direction)) * reach)
    }
    let body = roundedPolygon(corners, radius: size * 0.24)
    let middle = (corners[0] + corners[1] + corners[2]) / 3

    ctx.fill(body, color(0xF5B524))
    ctx.clipped(to: body) {
        ctx.fill(body, radial: [stop(0, 0xFFE873), stop(0.72, 0xFFCE3F), stop(1, 0xEFAD1C)], from: middle, radius: size)
        // The fibres run from the core of the wedge outwards.
        let core = corners[0] + (middle - corners[0]) * 0.12
        let fibres = CGMutablePath()
        for index in 0...9 {
            let edge = corners[1] + (corners[2] - corners[1]) * (0.06 + 0.88 * CGFloat(index) / 9)
            fibres.move(to: core)
            fibres.addLine(to: edge)
        }
        ctx.saveGState()
        ctx.setStrokeColor(color(0xDD9A14, 0.45))
        ctx.setLineWidth(1.4)
        ctx.setLineCap(.round)
        ctx.addPath(fibres)
        ctx.strokePath()
        ctx.restoreGState()
        // The core is firmer and darker; the top-left catches the light.
        ctx.glow(0xD98F10, 0.4, at: core, radius: size * 0.18)
        ctx.glow(0xFFF6C4, 0.4, at: middle + (corners[0] - middle) * 0.25, radius: size * 0.5, squash: 0.8)
        ctx.glow(0xFFFFFF, 0.22, at: middle + xy(-size * 0.35, -size * 0.4), radius: size * 0.35, squash: 0.6, rotation: -0.5)
        // The rim is where the fruit touched the heat.
        ctx.fill(body, radial: [stop(0.7, 0xC9820C, 0), stop(1, 0xC9820C, 0.32)], from: middle, radius: size)
    }
    ctx.stroke(body, color(0xD9951A, 0.55), width: 1.6)
}

/// A slice of champignon seen from above: a domed cap with a stem below it.
func drawMushroom(_ ctx: CGContext, seed: UInt64) {
    // Half width of the cap, height of the cap, half width of the stem, length of the stem.
    let capWidth: CGFloat = 44
    let capHeight: CGFloat = 46
    let stemWidth: CGFloat = 22
    let stemLength: CGFloat = 62
    // How far the cap reaches down on both sides of the stem.
    let underside: CGFloat = 10
    // Moves the shape so that the middle of the slice is at the origin.
    let lift = (stemLength - capHeight) / 2

    ctx.saveGState()
    ctx.translateBy(x: 0, y: -lift)

    // The cap from one corner to the other, over the top.
    func capArc() -> CGMutablePath {
        let path = CGMutablePath()
        path.move(to: xy(-capWidth, 0))
        path.addCurve(to: xy(capWidth, 0), control1: xy(-capWidth, -capHeight * 1.33), control2: xy(capWidth, -capHeight * 1.33))
        return path
    }

    let outline = capArc()
    outline.addQuadCurve(to: xy(stemWidth, underside), control: xy(capWidth * 0.72, underside * 0.9))
    outline.addLine(to: xy(stemWidth, stemLength - stemWidth))
    outline.addQuadCurve(to: xy(0, stemLength), control: xy(stemWidth, stemLength))
    outline.addQuadCurve(to: xy(-stemWidth, stemLength - stemWidth), control: xy(-stemWidth, stemLength))
    outline.addLine(to: xy(-stemWidth, underside))
    outline.addQuadCurve(to: xy(-capWidth, 0), control: xy(-capWidth * 0.72, underside * 0.9))
    outline.closeSubpath()

    let cap = capArc()
    cap.closeSubpath()

    ctx.fill(outline, color(0xEFDFC6))
    ctx.clipped(to: outline) {
        // The flesh of the cap.
        ctx.fill(cap, radial: [stop(0, 0xF3E7D3), stop(1, 0xE2CFB1)], from: xy(0, -capHeight * 0.3), radius: capWidth * 1.3)
        // Its skin: a thin brown band along the dome.
        ctx.clipped(to: cap) {
            ctx.stroke(capArc(), color(0x9A6841), width: 7)
        }
        // The gills on the underside, beside the stem.
        let gills = CGRect(x: -capWidth, y: 0, width: capWidth * 2, height: underside)
        ctx.fill(CGPath(rect: gills, transform: nil), color(0xD4B68D))
        ctx.clipped(to: CGPath(rect: gills, transform: nil)) {
            let threads = CGMutablePath()
            for index in -6...6 {
                threads.move(to: xy(0, -capHeight))
                threads.addLine(to: xy(CGFloat(index) / 6 * capWidth, underside))
            }
            ctx.stroke(threads, color(0xAB855C, 0.55), width: 1.2)
        }
        // The stem, in the same pale flesh.
        let stem = CGRect(x: -stemWidth, y: underside - 1, width: stemWidth * 2, height: stemLength - underside + 1)
        ctx.fill(CGPath(rect: stem, transform: nil), radial: [stop(0, 0xF8EFDF), stop(1, 0xE9D9BC)], from: xy(-stemWidth * 0.4, stemLength * 0.45), radius: stemLength)
        // The cap shades the top of the stem.
        ctx.glow(0x6B4423, 0.22, at: xy(0, underside), radius: stemWidth * 1.4, squash: 0.22)
        // Fibres along the stem.
        let fibres = CGMutablePath()
        for index in -1...1 {
            let x = CGFloat(index) * stemWidth * 0.45
            fibres.move(to: xy(x, stemLength * 0.35))
            fibres.addLine(to: xy(x, stemLength - 7))
        }
        ctx.stroke(fibres, color(0xD9C3A3, 0.55), width: 1.2)
        ctx.glow(0xFFFFFF, 0.2, at: xy(-capWidth * 0.45, -capHeight * 0.75), radius: capWidth * 0.55, squash: 0.7)
        ctx.glow(0x5A3418, 0.16, at: xy(capWidth * 0.6, stemLength * 0.25), radius: capWidth * 0.6)
    }
    ctx.stroke(outline, color(0x6E4A2A, 0.35), width: 1.6)
    ctx.restoreGState()
}

// MARK: - The set

let beef = Ingredient(name: "beef", size: CGSize(width: 106, height: 94), footprint: 50) { drawBeefSlice($0, seed: $1) }
let mushroom = Ingredient(name: "mushroom", size: CGSize(width: 96, height: 128), footprint: 60) { drawMushroom($0, seed: $1) }
let tomato = Ingredient(name: "tomato", size: CGSize(width: 138, height: 138), footprint: 68) { drawTomato($0, seed: $1) }
let pineapple = Ingredient(name: "pineapple", size: CGSize(width: 84, height: 84), footprint: 36) { drawPineapple($0, seed: $1) }
let pepperoni = Ingredient(name: "pepperoni", size: CGSize(width: 118, height: 118), footprint: 56) { drawPepperoni($0, seed: $1) }

func generatePizza(to folder: URL) {
    let geometry = PizzaGeometry()
    let dish = geometry.dish

    // Bases: dough and sauce, no toppings.
    let whole = Canvas()
    drawPizzaShadow(whole.context, shape: geometry.crust)
    drawPizza(whole.context, geometry)
    let wholeImage = whole.image
    Canvas.save(wholeImage, as: "pizza-whole.png", in: folder)

    let half = Canvas()
    drawPizzaShadow(half.context, shape: geometry.topHalf)
    drawHalfPizza(half.context, geometry)
    let halfImage = half.image
    Canvas.save(halfImage, as: "pizza-half.png", in: folder)

    // Toppings, in the order they are stacked: from the bottom up.
    let cheese = dish.layer { drawCheese($0) }

    let beefPieces = scatter(beef, count: 8, seed: 501, scale: 0.94...1.06, in: dish)
    let mushroomPieces = scatter(mushroom, count: 8, seed: 502, scale: 0.94...1.06, in: dish, room: 1.2, below: beefPieces)
    let tomatoPieces = scatter(tomato, count: 4, seed: 503, scale: 0.94...1.03, in: dish, room: 1.05, below: beefPieces + mushroomPieces)
    let pineapplePieces = scatter(pineapple, count: 12, seed: 504, scale: 0.94...1.06, in: dish, room: 1.15, below: beefPieces + mushroomPieces + tomatoPieces)
    let pepperoniPieces = scatter(pepperoni, count: 7, seed: 505, scale: 0.96...1.04, in: dish, room: 1.05, below: beefPieces + mushroomPieces + tomatoPieces + pineapplePieces)

    let layers: [(name: String, image: CGImage)] = [
        ("cheese", cheese),
        ("beef", dish.layer(beefPieces, of: beef)),
        ("mushroom", dish.layer(mushroomPieces, of: mushroom)),
        ("tomato", dish.layer(tomatoPieces, of: tomato)),
        ("pineapple", dish.layer(pineapplePieces, of: pineapple)),
        ("pepperoni", dish.layer(pepperoniPieces, of: pepperoni)),
    ]
    for layer in layers { Canvas.save(layer.image, as: "\(layer.name).png", in: folder.appendingPathComponent("toppings")) }

    // References: the bases with every topping on, as the app will show them.
    let everything = layers.map(\.image)
    let reference = stack([wholeImage] + everything)
    let topHalf = CGRect(x: 0, y: 0, width: Canvas.size, height: PizzaGeometry.cutLine)
    let halfReference = stack([halfImage] + everything, only: topHalf) { shadeCutEdge($0, geometry) }
    Canvas.save(reference, as: "pizza-whole-all-toppings.png", in: folder.appendingPathComponent("reference"))
    Canvas.save(halfReference, as: "pizza-half-all-toppings.png", in: folder.appendingPathComponent("reference"))

    // Single pieces for the list of ingredients.
    let singles: [(name: String, image: CGImage)] = [
        ("cheese", sprite(width: 190, height: 190) { drawCheesePiece($0, seed: 9001) }),
        ("beef", sprite(beef, seed: 9002)),
        ("mushroom", sprite(mushroom, seed: 9003)),
        ("tomato", sprite(tomato, seed: 9004)),
        ("pineapple", sprite(pineapple, seed: 9005)),
        ("pepperoni", sprite(pepperoni, seed: 9006)),
    ]
    for single in singles { Canvas.save(single.image, as: "\(single.name).png", in: folder.appendingPathComponent("sprites")) }

    // Everything on one picture.
    let cut = CGRect(x: 0, y: 0, width: Int(Canvas.size), height: 560)
    let sheet = overview(large: [wholeImage, reference, halfReference.cropping(to: cut)!], small: [halfImage] + singles.map(\.image))
    Canvas.save(sheet, as: "overview.png", in: folder)
}
