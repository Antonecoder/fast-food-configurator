import CoreGraphics
import Foundation

/// The geometry that every salad asset agrees on: a heap of salad in the well of the plate.
struct SaladGeometry {
    /// The salad reaches the wall of the well...
    static let toppingRadius: CGFloat = 384
    /// ...and the outer leaves of the heap flop over it onto the rim, as a full plate does.
    static let spillRadius: CGFloat = 436

    let plate: Plate
    let dish: DishGeometry

    init() {
        plate = Plate()
        dish = DishGeometry(
            center: Canvas.center,
            radius: Plate.radius,
            toppingRadius: Self.toppingRadius,
            toppingClip: circle(center: Canvas.center, radius: Self.spillRadius)
        )
    }
}

// MARK: - Leaves

/// A leaf of romaine: long, with a pale stalk, a broad rib down the middle and a ruffled edge.
func drawRomaine(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let length: CGFloat = 190
    let width: CGFloat = 100
    let ruffle = rng.unit(0.07...0.1)
    let waves = rng.unit(4.0...6.0)
    let phase = rng.unit(0...(2 * .pi))
    // Not every leaf is the same green.
    let tone = rng.double(0...1)

    /// Half the width of the leaf at `t` (0 is the stalk, 1 the tip): narrow at the stalk, widest past the middle, pointed at the tip.
    func halfWidth(_ t: CGFloat) -> CGFloat {
        width / 2 * pow(sin(pow(t, 0.75) * .pi), 0.7) * (1 + ruffle * sin(t * waves * 2 * .pi + phase))
    }

    // The stalk continues into the rib.
    ctx.fill(oval(center: xy(-length / 2 + 10, 0), width: 44, height: 17), color(0xE6F2C8))

    var top: [CGPoint] = []
    var bottom: [CGPoint] = []
    for step in 0...24 {
        let t = CGFloat(step) / 24
        let half = halfWidth(t)
        top.append(xy(-length / 2 + length * t, -half))
        bottom.append(xy(-length / 2 + length * t, half))
    }
    let leaf = smoothPath(top + bottom.reversed(), closed: true)
    // The leaf folds along its rib: one half is lifted towards the light, the other lies in its shade.
    ctx.fill(leaf, linear: [
        stop(0, blend(0x86CB5C, 0x62B046, tone)), stop(0.42, blend(0xAEDC7C, 0x86C85E, tone)),
        stop(0.56, blend(0x8FCF66, 0x6AB94A, tone)), stop(1, blend(0x4E9C3C, 0x357A2C, tone)),
    ], from: xy(0, -width / 2), to: xy(0, width / 2))
    ctx.clipped(to: leaf) {
        // The rib is broad at the stalk and tapers into the tip.
        let rib = smoothPath(
            [xy(-length / 2 + 6, -9), xy(-length * 0.15, -8), xy(length * 0.3, -5), xy(length * 0.47, 0), xy(length * 0.3, 5), xy(-length * 0.15, 8), xy(-length / 2 + 6, 9)],
            closed: true
        )
        ctx.fill(rib, color(0xE9F4CE, 0.9))
        // The fold throws a thin shadow along one side of the rib.
        ctx.stroke(line(xy(-length * 0.4, 8), xy(length * 0.3, 4)), color(0x4E9C3C, 0.5), width: 2)
        // Veins run from the rib out to the edge.
        let veins = CGMutablePath()
        for index in 1...7 {
            let t = CGFloat(index) / 8.5
            let x = -length / 2 + length * t
            let half = halfWidth(t)
            for side in [CGFloat(-1), 1] {
                veins.move(to: xy(x, 0))
                veins.addQuadCurve(to: xy(x + 22, side * half * 0.9), control: xy(x + 10, side * half * 0.5))
            }
        }
        ctx.stroke(veins, color(0xCDEDA0, 0.55), width: 1.4)
        // The top-left catches the light.
        ctx.glow(0xFFFFFF, 0.14, at: xy(-30, -28), radius: 70, squash: 0.5)
    }
    // A fine outline keeps the leaf readable where it lies on other leaves.
    ctx.stroke(leaf, color(0x2C6A26, 0.5), width: 1.8)
}

/// A leaf of butterhead lettuce: round and soft, with a frilly edge and folds that catch the light.
func drawButterLettuce(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let radius: CGFloat = 72
    let tone = rng.double(0...1)
    let outline = blobOutline(center: .zero, radius: radius, roughness: 0.13, waves: 10, samples: 120, seed: seed)
    let leaf = smoothPath(outline, closed: true)
    ctx.fill(leaf, radial: [stop(0, blend(0xC4E88E, 0xA2D66E, tone)), stop(1, blend(0x7FC151, 0x5EA63E, tone))], from: xy(-14, -14), radius: 96)
    ctx.clipped(to: leaf) {
        // The veins fan out from where the stalk was attached.
        let base = xy(-30, 34)
        let veins = CGMutablePath()
        for index in 0..<8 {
            let direction = CGFloat(index) * 2 * .pi / 8 + 0.25
            let out = xy(cos(direction), sin(direction))
            veins.move(to: base)
            veins.addQuadCurve(to: base + out * 100, control: base + out * 45 + turned(out, by: 1.4) * 12)
        }
        ctx.stroke(veins, color(0xE0F5B2, 0.45), width: 1.6)
        // The edge is frilly: every lobe is lit, and every fold between the lobes lies in the shade.
        for point in outline {
            let howFar = hypot(point.x, point.y)
            if howFar > radius * 1.03 {
                ctx.glow(0xE9FBC0, 0.42, at: point * 0.88, radius: 14)
            } else if howFar < radius * 0.97 {
                ctx.glow(0x3D8632, 0.34, at: point * 0.9, radius: 12)
            }
        }
        ctx.glow(0xFFFFFF, 0.16, at: xy(-22, -24), radius: 36, squash: 0.7)
        ctx.glow(0x3E7F2A, 0.25, at: base, radius: 22)
    }
    ctx.stroke(leaf, color(0x3D8632, 0.5), width: 1.8)
}

// MARK: - Herbs

/// The stem shared by the sprigs of cilantro and parsley: fine, with three leaflets at its end.
private func herbStem(_ ctx: CGContext) {
    ctx.saveGState()
    ctx.setStrokeColor(color(0x86BC5C))
    ctx.setLineWidth(2.6)
    ctx.setLineCap(.round)
    ctx.move(to: xy(-8, 30))
    ctx.addQuadCurve(to: xy(0, 2), control: xy(-4, 16))
    ctx.strokePath()
    ctx.restoreGState()
}

/// A sprig of cilantro: a fine stem with three soft, scalloped leaflets.
func drawCilantro(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    herbStem(ctx)
    for at in [xy(-17, -8), xy(17, -8), xy(0, -22)] {
        let leaflet = blob(center: at, radius: 15, roughness: 0.13, waves: 5, samples: 40, seed: rng.next())
        ctx.fill(leaflet, radial: [stop(0, 0x90CE64), stop(1, 0x4C9C3A)], from: at, radius: 15)
        ctx.stroke(leaflet, color(0x3C8230, 0.5), width: 1)
    }
}

/// A sprig of parsley: like cilantro, but darker, with each leaflet cut into three lobes.
func drawParsley(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    herbStem(ctx)
    for at in [xy(-17, -8), xy(17, -8), xy(0, -22)] {
        let turn = rng.angle()
        let leaflet = smoothPath(lobedOutline(center: .zero, radius: 16, lobes: 3, depth: 0.3).map { turned($0, by: turn) + at }, closed: true)
        ctx.fill(leaflet, radial: [stop(0, 0x58A64A), stop(1, 0x2A6A2A)], from: at, radius: 16)
        ctx.stroke(leaflet, color(0x1F5522, 0.5), width: 1)
    }
}

/// A sprig of dill: a stem with feathery branches. Every thread has a dark outline,
/// because a pale thread as fine as this one vanishes against the leaves.
func drawDill(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let base = xy(-14, 54)
    let bend = xy(-16, 0)
    let tip = xy(10, -48)
    let outline = CGMutablePath()
    let core = CGMutablePath()

    // One thread: a line that bends a little on its way. Returns where it ends.
    @discardableResult
    func thread(from start: CGPoint, towards direction: CGFloat, length: CGFloat) -> CGPoint {
        let sway = direction + rng.unit(-0.15...0.15)
        let reach = xy(cos(sway), sin(sway)) * length
        let bow = rng.unit(-0.16...0.16) * length
        let sideways = xy(-sin(direction), cos(direction)) * bow
        let end = start + reach
        for lines in [outline, core] {
            lines.move(to: start)
            lines.addQuadCurve(to: end, control: start + reach * 0.5 + sideways)
        }
        return end
    }

    // A few threads spreading from one point, like the leaflets at the end of a feather.
    func tuft(at origin: CGPoint, around direction: CGFloat, spread: CGFloat, count: Int, length: ClosedRange<CGFloat>) {
        for index in 0..<count {
            let step = CGFloat(index) / CGFloat(count - 1) - 0.5
            thread(from: origin, towards: direction + step * spread, length: rng.unit(length))
        }
    }

    // The stem.
    for lines in [outline, core] {
        lines.move(to: base)
        lines.addQuadCurve(to: tip, control: bend)
    }

    // A branch on either side at every station, shorter towards the tip.
    for (index, t) in [CGFloat(0.3), 0.48, 0.66, 0.84].enumerated() {
        let root = onCurve(from: base, control: bend, to: tip, at: t)
        let side: CGFloat = index.isMultiple(of: 2) ? -1 : 1
        let length = rng.unit(30...38) * (1 - 0.5 * t)
        let direction = -CGFloat.pi / 2 + side * rng.unit(0.75...0.95)
        let end = thread(from: root, towards: direction, length: length)
        tuft(at: end, around: direction, spread: 1.7, count: 4, length: 15...23)
        tuft(at: root + (end - root) * 0.55, around: direction - side, spread: 0.7, count: 2, length: 10...15)
    }
    // The tuft on top.
    tuft(at: tip, around: -CGFloat.pi / 2, spread: 2.0, count: 5, length: 18...26)

    ctx.stroke(outline, color(0x245F2A), width: 3.8, cap: .round)
    ctx.stroke(core, color(0x7DBA52), width: 1.7, cap: .round)
}

// MARK: - Vegetables and cheese

/// A seed of the tomato: a drop `length` long whose narrow end is turned to `towards`.
private func seedShape(at base: CGPoint, towards: CGFloat, length: CGFloat, width: CGFloat) -> CGPath {
    let along = xy(cos(towards), sin(towards))
    let across = xy(-along.y, along.x)
    // Narrow where it hangs on the wall, widest about half-way, round at the far end.
    let spine = (0...8).map { along * (length * CGFloat($0) / 8) }
    let bulge = (0...8).map { step -> CGFloat in
        let t = CGFloat(step) / 8
        return pow(sin(t * .pi), 0.7) * (1.2 - 0.4 * t) * width / 2
    }
    let points = zip(spine, bulge).map { base + $0 + across * $1 }
        + zip(spine, bulge).reversed().map { base + $0 + across * (-$1) }
    return smoothPath(points, closed: true)
}

/// Half a cherry tomato lying cut side up: the rounded skin shows as a crescent under the cut face.
/// The cut face is flesh from edge to edge; the seeds lie loose in its three lobes.
func drawCherryTomato(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let r: CGFloat = 36
    let faceCentre = xy(0, -2)
    let skinCentre = xy(0, 10)

    // The skin side, seen a little from above: darker where it turns away from the light, with a gloss.
    let skin = circle(center: skinCentre, radius: r)
    ctx.fill(skin, linear: [stop(0, 0xD0301F), stop(0.6, 0xB02014), stop(1, 0x90140C)], from: xy(0, r * 0.6), to: xy(0, r + 10))
    ctx.clipped(to: skin) {
        // The cut face lies above the skin, so its edge throws a narrow shadow on it.
        ctx.glow(0x5E0803, 0.5, at: xy(0, r * 0.93), radius: r, squash: 0.1)
        ctx.glow(0xFFFFFF, 0.35, at: xy(-r * 0.45, r * 1.14), radius: r * 0.3, squash: 0.3)
    }

    // The cut face is seen a little from above, so it is drawn as a disc that is flattened a little.
    ctx.saveGState()
    ctx.translateBy(x: faceCentre.x, y: faceCentre.y)
    ctx.scaleBy(x: 1, y: 0.96)
    let face = circle(center: .zero, radius: r)
    ctx.fill(face, radial: [stop(0, 0xF2735B), stop(0.62, 0xEC5A45), stop(0.82, 0xDF382A), stop(1, 0xC8241A)], from: .zero, radius: r)
    ctx.clipped(to: face) {
        // Thin pale walls divide the flesh into three lobes, at uneven angles as in a real fruit.
        let turn = rng.angle()
        let walls = [turn, turn + 2.3, turn + 4.4]

        // The lobes between the walls are jelly: lighter, and most of all in their middle.
        for index in 0..<3 {
            let next = index < 2 ? walls[index + 1] : walls[0] + 2 * .pi
            let middle = (walls[index] + next) / 2
            ctx.glow(0xF98A72, 0.36, at: xy(cos(middle), sin(middle)) * (r * 0.46), radius: r * 0.4, squash: 0.85, rotation: middle)
        }
        let partitions = CGMutablePath()
        for wall in walls {
            let outward = xy(cos(wall), sin(wall))
            let bow = rng.unit(-0.09...0.09) * r
            let sideways = xy(-outward.y, outward.x) * bow
            partitions.move(to: outward * (r * 0.05))
            partitions.addQuadCurve(to: outward * (r * 0.86), control: outward * (r * 0.46) + sideways)
        }
        ctx.stroke(partitions, color(0xF8AE9D, 0.3), width: 2.6, cap: .round)
        ctx.stroke(partitions, color(0xF9CDBF, 0.55), width: 1.1, cap: .round)
        // The core, where the walls meet.
        ctx.glow(0xFAD6C9, 0.6, at: .zero, radius: r * 0.12)

        // Seeds lie loose in the lobes, mostly pointing to or from the core, and a few sit around the core.
        let length: CGFloat = 5.6
        var seeds: [(at: CGPoint, towards: CGFloat)] = []
        for index in 0..<3 {
            let next = index < 2 ? walls[index + 1] : walls[0] + 2 * .pi
            for _ in 0..<7 {
                let angle = walls[index] + (next - walls[index]) * rng.unit(0.2...0.8)
                let howFar = r * sqrt(rng.unit(0.05...0.56))
                let towards = angle + (rng.bool() ? 0 : .pi) + rng.unit(-0.45...0.45)
                seeds.append((at: xy(cos(angle), sin(angle)) * howFar, towards: towards))
            }
        }
        for _ in 0..<3 {
            let angle = rng.angle()
            let howFar = r * rng.unit(0.08...0.18)
            seeds.append((at: xy(cos(angle), sin(angle)) * howFar, towards: rng.angle()))
        }
        // The jelly around each seed first, so that no seed is hazed over by its neighbour's jelly.
        for seed in seeds {
            let middle = seed.at + xy(cos(seed.towards), sin(seed.towards)) * (length / 2)
            ctx.glow(0xF9A48F, 0.5, at: middle, radius: 5, squash: 0.7, rotation: seed.towards)
        }
        for seed in seeds {
            let drop = seedShape(at: seed.at, towards: seed.towards, length: length, width: 3.4)
            ctx.fill(drop, color(0xF6E8B4))
            ctx.stroke(drop, color(0xC49A4E, 0.9), width: 0.9)
        }

        // The wall of the fruit is a shade deeper than the juicy middle.
        ctx.fill(face, radial: [stop(0.8, 0xC42118, 0), stop(0.92, 0xC42118, 0.45), stop(1, 0xA3130C, 0.7)], from: .zero, radius: r)
        // The face is a little domed: its near edge is in shade, its far edge catches the light.
        ctx.glow(0x8F120A, 0.22, at: xy(0, r * 0.98), radius: r * 0.8, squash: 0.1)
        ctx.glow(0xFFB09A, 0.25, at: xy(0, -r * 0.92), radius: r * 0.7, squash: 0.16)
        // A cut tomato is wet: a soft sheen and one small hard highlight.
        ctx.glow(0xFFFFFF, 0.16, at: xy(-0.42, -0.45) * r, radius: 0.5 * r)
        ctx.glow(0xFFFFFF, 0.6, at: xy(-0.36, -0.4) * r, radius: 0.16 * r, squash: 0.45, rotation: -0.5)
    }
    ctx.stroke(face, color(0xA8140C, 0.8), width: 1.4)
    ctx.restoreGState()
}

/// A slice of cucumber, seen from above.
func drawCucumberSlice(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let r: CGFloat = 43
    let body = blob(center: .zero, radius: r, roughness: 0.01, waves: 4, samples: 48, seed: seed)
    // The outermost band is the skin.
    ctx.fill(body, radial: [stop(0, 0xF2F8D8), stop(0.6, 0xE2F0BE), stop(0.86, 0xCBE496), stop(0.915, 0x86B948), stop(1, 0x3F8030)], from: .zero, radius: r)
    ctx.clipped(to: body) {
        let turn = rng.angle()
        for index in 0..<3 {
            drawSeedFan(ctx, center: .zero, radius: r, middle: turn + CGFloat(index) * 2 * .pi / 3, seed: rng.next(), flesh: (near: 0xF8FBE8, far: 0xEEF6D2), seedColour: 0xF6F9DE, seedEdge: 0xBDD292)
        }
        // Fine rays from the core.
        let rays = CGMutablePath()
        for index in 0..<12 {
            let angle = CGFloat(index) * .pi / 6
            let outward = xy(cos(angle), sin(angle))
            rays.move(to: outward * (r * 0.25))
            rays.addLine(to: outward * (r * 0.85))
        }
        ctx.stroke(rays, color(0xB4D48A, 0.4), width: 1)
        ctx.glow(0xFFFFFF, 0.22, at: xy(-0.4, -0.45) * r, radius: 0.5 * r)
    }
}

/// A slice of avocado: dark skin on the outside, yellow towards where the stone was.
func drawAvocadoSlice(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let outer: CGFloat = 88
    let inner: CGFloat = 50
    let middle = xy(0, 58)
    let span = rng.unit(2.0...2.5)
    var points: [CGPoint] = []
    for step in 0...10 {
        let angle = -CGFloat.pi / 2 - span / 2 + span * CGFloat(step) / 10
        points.append(middle + xy(cos(angle), sin(angle)) * outer)
    }
    for step in 0...10 {
        let angle = -CGFloat.pi / 2 + span / 2 - span * CGFloat(step) / 10
        points.append(middle + xy(cos(angle), sin(angle)) * inner)
    }
    let slice = smoothPath(points, closed: true)
    // Pale yellow next to the stone, greener towards the skin, then the dark skin itself.
    ctx.fill(slice, radial: [
        stop(0.55, 0xF4F2A6), stop(0.6, 0xEDEB92), stop(0.75, 0xD2DF70), stop(0.88, 0xA9D254),
        stop(0.952, 0x7FBF46), stop(0.968, 0x2C6627), stop(1, 0x22521F),
    ], from: middle, radius: outer)
    ctx.clipped(to: slice) {
        // Glossy flesh.
        ctx.glow(0xFFFFFF, 0.2, at: xy(-18, -14), radius: 52, squash: 0.2, rotation: -0.06)
        ctx.glow(0xFFFFFF, 0.28, at: xy(-38, -16), radius: 12, squash: 0.45, rotation: -0.06)
    }
}

/// A cube of feta: a white block with a crumbly top.
func drawFetaCube(_ ctx: CGContext, seed: UInt64) {
    var rng = SplitMix64(seed: seed)
    let half: CGFloat = 30
    let depth: CGFloat = 13
    // Hand-cut, so the corners are a little out of true.
    let corners = [
        xy(-half, -half + rng.unit(-3...3)), xy(half, -half + rng.unit(-3...3)),
        xy(half + rng.unit(-4...4), half + rng.unit(-2...2)), xy(-half + rng.unit(-4...4), half + rng.unit(-2...2)),
    ]
    let top = roundedPolygon(corners, radius: 3)
    let front = roundedPolygon([corners[3], corners[2], corners[2] + xy(0, depth), corners[3] + xy(0, depth)], radius: 3)
    ctx.fill(front, linear: [stop(0, 0xEBE3CC), stop(1, 0xDCD2B6)], from: xy(0, half), to: xy(0, half + depth))
    ctx.fill(top, linear: [stop(0, 0xFDFBF3), stop(1, 0xF0EAD8)], from: xy(-half, -half), to: xy(half, half))
    ctx.clipped(to: top) {
        for _ in 0..<12 {
            let crumb = rng.point(in: .zero, radius: half * 0.8)
            ctx.glow(0xDDD3B8, rng.double(0.3...0.6), at: crumb, radius: rng.unit(1.2...2.6))
        }
        ctx.glow(0xFFFFFF, 0.25, at: xy(-half * 0.5, -half * 0.5), radius: half * 0.8)
    }
    ctx.stroke(top, color(0xD8CDB0, 0.7), width: 1.2)
    ctx.stroke(front, color(0xC9BC9C, 0.7), width: 1.2)
}

// MARK: - The set

let romaine = Ingredient(name: "romaine", size: CGSize(width: 212, height: 116), footprint: 90) { drawRomaine($0, seed: $1) }
let butterLettuce = Ingredient(name: "butter-lettuce", size: CGSize(width: 168, height: 168), footprint: 64) { drawButterLettuce($0, seed: $1) }
let dill = Ingredient(name: "dill", size: CGSize(width: 140, height: 156), footprint: 46) { drawDill($0, seed: $1) }
let parsley = Ingredient(name: "parsley", size: CGSize(width: 62, height: 70), footprint: 26) { drawParsley($0, seed: $1) }
let cilantro = Ingredient(name: "cilantro", size: CGSize(width: 62, height: 70), footprint: 26) { drawCilantro($0, seed: $1) }
let cherryTomato = Ingredient(name: "tomato", size: CGSize(width: 80, height: 96), footprint: 37) { drawCherryTomato($0, seed: $1) }
let cucumber = Ingredient(name: "cucumber", size: CGSize(width: 90, height: 90), footprint: 43) { drawCucumberSlice($0, seed: $1) }
let avocado = Ingredient(name: "avocado", size: CGSize(width: 176, height: 84), footprint: 62) { drawAvocadoSlice($0, seed: $1) }
let feta = Ingredient(name: "feta", size: CGSize(width: 70, height: 84), footprint: 36) { drawFetaCube($0, seed: $1) }

/// Lays a ring of romaine as part of a rosette: the stalks point towards the middle of the plate and the tips droop outwards.
private func romaineRing(count: Int, seed: UInt64, from inner: CGFloat, to outer: CGFloat, scale: ClosedRange<CGFloat>, in dish: DishGeometry) -> [Piece] {
    var rng = SplitMix64(seed: seed)
    return (0..<count).map { index in
        let direction = CGFloat(index) / CGFloat(count) * 2 * .pi + rng.unit(-0.1...0.1)
        let howFar = sqrt(rng.unit(inner * inner...outer * outer))
        let centre = dish.center + xy(cos(direction), sin(direction)) * howFar
        let size = romaine.footprint * rng.unit(scale)
        return Piece(center: centre, angle: direction + rng.unit(-0.12...0.12), size: size, seed: rng.next())
    }
}

/// Lays pieces over a ring: no further from the middle than `outer`, and no closer than `inner`.
private func ringPieces(_ ingredient: Ingredient, count: Int, seed: UInt64, from inner: CGFloat, to outer: CGFloat, scale: ClosedRange<CGFloat>, in dish: DishGeometry) -> [Piece] {
    var rng = SplitMix64(seed: seed)
    return (0..<count).map { index in
        let direction = CGFloat(index) / CGFloat(count) * 2 * .pi + rng.unit(-0.35...0.35)
        let howFar = sqrt(rng.unit(inner * inner...outer * outer))
        let centre = dish.center + xy(cos(direction), sin(direction)) * howFar
        let size = ingredient.footprint * rng.unit(scale)
        return Piece(center: centre, angle: rng.angle(), size: size, seed: rng.next())
    }
}

func generateSalad(to folder: URL) {
    let geometry = SaladGeometry()
    let dish = geometry.dish

    // Base: the plate on its own.
    let base = Canvas()
    geometry.plate.draw(base.context)
    let baseImage = base.image
    Canvas.save(baseImage, as: "salad-plate.png", in: folder)

    // Toppings, in the order they are stacked: from the bottom up.
    // The heap is three tiers of leaves, each lying on the one below it, which is what makes it look tall:
    // an outer ring of romaine drooping over the rim, a smaller ring inside it, butterhead in the middle.
    let romainePieces = romaineRing(count: 17, seed: 701, from: 262, to: 300, scale: 1.08...1.24, in: dish)
        + romaineRing(count: 11, seed: 711, from: 128, to: 170, scale: 0.86...0.98, in: dish)
    let butterPieces = ringPieces(butterLettuce, count: 18, seed: 702, from: 20, to: 170, scale: 0.95...1.15, in: dish)
    // What lies on top is heaped too: bigger towards the middle, smaller towards the edge.
    let heap: CGFloat = 0.2
    let parsleyPieces = scatter(parsley, count: 16, seed: 704, scale: 1.0...1.2, in: dish, room: 0.85, mound: heap)
    let cilantroPieces = scatter(cilantro, count: 16, seed: 705, scale: 1.0...1.2, in: dish, room: 0.85, mound: heap)
    let tomatoPieces = scatter(cherryTomato, count: 14, seed: 706, scale: 1.0...1.15, in: dish, mound: heap)
    let cucumberPieces = scatter(cucumber, count: 12, seed: 707, scale: 1.0...1.15, in: dish, below: tomatoPieces, mound: heap)
    let avocadoPieces = scatter(avocado, count: 10, seed: 708, scale: 1.0...1.15, in: dish, room: 0.9, mound: heap)
    let fetaPieces = scatter(feta, count: 14, seed: 709, scale: 0.95...1.1, in: dish, below: tomatoPieces + cucumberPieces, mound: heap)
    // Dill lies on top of everything: its fine threads are lost under the other toppings.
    let dillPieces = scatter(dill, count: 13, seed: 703, scale: 1.15...1.3, in: dish, room: 0.9, mound: heap)

    // Leaves throw a deeper shadow than flat pieces: the heap is thick.
    let leaf = Shadow(right: 5, down: 10, blur: 10, alpha: 0.32)
    let layers: [(name: String, image: CGImage)] = [
        ("romaine", dish.layer(mound: 0.6) { ctx in
            // The heap stands proud of the plate, so it throws a wide shadow on it.
            let cast = dish.center + xy(18, 34)
            ctx.fill(circle(center: cast, radius: SaladGeometry.toppingRadius), radial: [stop(0, 0x1B0A02, 0.26), stop(0.82, 0x1B0A02, 0.22), stop(1, 0x1B0A02, 0)], from: cast, radius: SaladGeometry.toppingRadius)
            for piece in romainePieces { stamp(ctx, romaine, piece, shadow: leaf) }
        }),
        ("butter-lettuce", dish.layer(butterPieces, of: butterLettuce, shadow: leaf, mound: 0.6)),
        ("parsley", dish.layer(parsleyPieces, of: parsley, shadow: leaf, mound: 0.6)),
        ("cilantro", dish.layer(cilantroPieces, of: cilantro, shadow: leaf, mound: 0.6)),
        ("tomato", dish.layer(tomatoPieces, of: cherryTomato, mound: 0.6)),
        ("cucumber", dish.layer(cucumberPieces, of: cucumber, mound: 0.6)),
        ("avocado", dish.layer(avocadoPieces, of: avocado, mound: 0.6)),
        ("feta", dish.layer(fetaPieces, of: feta, mound: 0.6)),
        ("dill", dish.layer(dillPieces, of: dill, shadow: leaf, mound: 0.6)),
    ]
    for layer in layers { Canvas.save(layer.image, as: "\(layer.name).png", in: folder.appendingPathComponent("toppings")) }

    // Reference: the salad with every ingredient on, as the app will show it.
    let reference = stack([baseImage] + layers.map(\.image))
    Canvas.save(reference, as: "salad-all-toppings.png", in: folder.appendingPathComponent("reference"))

    // Single pieces for the list of ingredients.
    let singles: [(name: String, image: CGImage)] = [
        ("feta", sprite(feta, seed: 9201)),
        ("romaine", sprite(romaine, seed: 9202)),
        ("butter-lettuce", sprite(butterLettuce, seed: 9203)),
        ("cilantro", sprite(cilantro, seed: 9204)),
        ("parsley", sprite(parsley, seed: 9205)),
        ("dill", sprite(dill, seed: 9206)),
        ("avocado", sprite(avocado, seed: 9207)),
        ("tomato", sprite(cherryTomato, seed: 9208)),
        ("cucumber", sprite(cucumber, seed: 9209)),
    ]
    for single in singles { Canvas.save(single.image, as: "\(single.name).png", in: folder.appendingPathComponent("sprites")) }

    // Everything on one picture.
    let sheet = overview(large: [baseImage, reference], small: singles.map(\.image))
    Canvas.save(sheet, as: "overview.png", in: folder)
}
