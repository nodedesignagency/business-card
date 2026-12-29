import SwiftUI

/// The woven strap, drawn as a ribbon along the rig. It twists when the card turns,
/// narrowing to an edge where it shows its other side.
struct Strap: View {
    let rig: Rig
    let name: String

    private static let width = 34.0
    private static let weave = 2.4

    var body: some View {
        Canvas { context, _ in
            guard let ribbon = Ribbon(rig: rig, halfWidth: Self.width / 2 * rig.scale) else { return }
            draw(ribbon, in: context)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ ribbon: Ribbon, in context: GraphicsContext) {
        var shaded = context
        shaded.addFilter(.shadow(color: Color(hex: 0x0B1A3A).opacity(0.42), radius: 7, x: -7, y: 12))
        shaded.fill(ribbon.outline, with: .color(.red))

        // Threads across the strap, alternating dark and light.
        var dark = Path(), light = Path()
        for thread in 0..<Int(ribbon.length / Self.weave) {
            let slice = ribbon.slice(at: Double(thread) * Self.weave)
            if thread.isMultiple(of: 2) { light.addLines(slice.edges(1)) } else { dark.addLines(slice.edges(1)) }
        }
        context.stroke(dark, with: .color(Color(hex: 0x5A020C).opacity(0.26)), lineWidth: 0.9)
        context.stroke(light, with: .color(.white.opacity(0.12)), lineWidth: 0.9)

        // Bound edges.
        for side in [0.94, -0.94] {
            context.stroke(ribbon.line(at: side), with: .color(Color(hex: 0x6D0410).opacity(0.62)), lineWidth: 1.6)
        }
        for side in [0.8, -0.8] {
            context.stroke(ribbon.line(at: side), with: .color(.white.opacity(0.18)), lineWidth: 0.8)
        }

        lettering(on: ribbon, in: context)
        stitching(on: ribbon, in: context)

        // The last stretch darkens as it goes through the slot.
        let end = ribbon.slice(at: ribbon.length)
        let start = ribbon.slice(at: ribbon.length - 9 * rig.scale)
        var tuck = Path()
        tuck.addLines(start.edges(1) + end.edges(1).reversed())
        tuck.closeSubpath()
        context.fill(tuck, with: .linearGradient(
            Gradient(colors: [Color(hex: 0x2A0008).opacity(0), Color(hex: 0x2A0008).opacity(0.7)]),
            startPoint: start.centre, endPoint: end.centre
        ))
    }

    /// The name, woven letter by letter down the front of the strap.
    private func lettering(on ribbon: Ribbon, in context: GraphicsContext) {
        let letters = Array(name.uppercased() + "   ")
        let printed = letters.map { letter in
            context.resolve(Text(verbatim: String(letter)).font(.headline(18 * rig.scale)).foregroundStyle(Color.stock))
        }
        let advance = 7.6 * rig.scale
        var position = ribbon.length - 52 * rig.scale
        var index = letters.count - 1
        while position > 4 {
            let slice = ribbon.slice(at: position)
            if letters[index] != " ", slice.reach > 3 {
                var local = context
                local.translateBy(x: slice.centre.x, y: slice.centre.y)
                local.rotate(by: .radians(slice.direction))
                local.scaleBy(x: 1, y: slice.reach / ribbon.halfWidth)
                local.draw(printed[index], at: .zero, anchor: .center)
            }
            index = (index + letters.count - 1) % letters.count
            position -= advance
        }
    }

    /// A box stitch where the strap folds back on itself.
    private func stitching(on ribbon: Ribbon, in context: GraphicsContext) {
        let top = ribbon.slice(at: ribbon.length - 40 * rig.scale).edges(0.68)
        let bottom = ribbon.slice(at: ribbon.length - 22 * rig.scale).edges(0.68)
        var stitches = Path()
        stitches.addLines([top[0], top[1], bottom[1], bottom[0]])
        stitches.closeSubpath()
        stitches.addLines([top[0], bottom[1]])
        stitches.addLines([top[1], bottom[0]])
        context.stroke(stitches, with: .color(.stock.opacity(0.82)), style: StrokeStyle(lineWidth: 1.1, dash: [3, 2]))
    }
}

/// A smooth strip through the rig's points.
private struct Ribbon {
    struct Slice {
        var centre: CGPoint
        /// Unit vector across the strap.
        var across: Vector
        /// Signed half width. Negative where the strap shows its back.
        var reach: Double
        var travelled: Double

        /// The way the strap runs, in radians.
        var direction: Double { atan2(-across.x, across.y) }

        /// The points either side of the middle, as a fraction of the half width.
        func edges(_ fraction: Double) -> [CGPoint] {
            let offset = across * (reach * fraction)
            return [CGPoint(x: centre.x + offset.x, y: centre.y + offset.y),
                    CGPoint(x: centre.x - offset.x, y: centre.y - offset.y)]
        }
    }

    let halfWidth: Double
    private var slices: [Slice] = []

    var length: Double { slices.last?.travelled ?? 0 }

    init?(rig: Rig, halfWidth: Double) {
        self.halfWidth = halfWidth
        let points = Self.smooth(rig.strap.map(\.position))
        guard points.count > 2 else { return nil }

        var travelled = 0.0
        for index in points.indices {
            let before = points[max(index - 1, 0)], after = points[min(index + 1, points.count - 1)]
            let along: Vector = after - before
            let length: Double = max(along.length, 0.0001)
            if index > 0 { travelled += (points[index] - before).length }
            slices.append(Slice(
                centre: CGPoint(x: points[index].x, y: points[index].y),
                across: Vector(-along.y, along.x) / length,
                reach: halfWidth,
                travelled: travelled
            ))
        }

        // The top is held flat, and the twist gathers towards the card.
        let turned = cos(rig.yaw)
        for index in slices.indices {
            let progress = slices[index].travelled / max(travelled, 0.0001)
            let eased = progress * progress * (3 - 2 * progress)
            let reach = halfWidth * (1 + (turned - 1) * eased)
            slices[index].reach = abs(reach) < 1.2 ? (reach < 0 ? -1.2 : 1.2) : reach
        }
    }

    /// Catmull-Rom through the points, starting a little above the first so the strap always leaves the screen.
    private static func smooth(_ points: [Vector]) -> [Vector] {
        guard points.count > 2 else { return points }
        let lead: Vector = (points[1] - points[0]) * 1.2
        var result: [Vector] = [points[0] - lead - Vector(0, 8)]
        for index in 0..<points.count - 1 {
            let a: Vector = points[max(index - 1, 0)]
            let b: Vector = points[index]
            let c: Vector = points[index + 1]
            let d: Vector = points[min(index + 2, points.count - 1)]

            // The curve's coefficients, spelled out in steps the compiler can check quickly.
            let first: Vector = c - a
            var second: Vector = a * 2.0
            second -= b * 5.0
            second += c * 4.0
            second -= d
            var third: Vector = b * 3.0
            third -= a
            third -= c * 3.0
            third += d

            for step in 0..<8 {
                let t = Double(step) / 8
                var point: Vector = b * 2.0
                point += first * t
                point += second * (t * t)
                point += third * (t * t * t)
                result.append(point * 0.5)
            }
        }
        result.append(points[points.count - 1])
        return result
    }

    var outline: Path {
        var path = Path()
        path.addLines(side(1) + side(-1).reversed())
        path.closeSubpath()
        return path
    }

    func line(at fraction: Double) -> Path {
        var path = Path()
        path.addLines(side(fraction))
        return path
    }

    private func side(_ fraction: Double) -> [CGPoint] {
        slices.map { slice in
            let offset = slice.across * (abs(slice.reach) * fraction)
            return CGPoint(x: slice.centre.x + offset.x, y: slice.centre.y + offset.y)
        }
    }

    func slice(at distance: Double) -> Slice {
        let next = slices.firstIndex { $0.travelled >= distance } ?? slices.count - 1
        guard next > 0 else { return slices[0] }
        let a = slices[next - 1], b = slices[next]
        let t = min(max((distance - a.travelled) / max(b.travelled - a.travelled, 0.0001), 0), 1)
        let x: Double = a.centre.x + (b.centre.x - a.centre.x) * t
        let y: Double = a.centre.y + (b.centre.y - a.centre.y) * t
        let across: Vector = a.across + (b.across - a.across) * t
        return Slice(
            centre: CGPoint(x: x, y: y),
            across: across,
            reach: a.reach + (b.reach - a.reach) * t,
            travelled: distance
        )
    }
}
