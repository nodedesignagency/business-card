import SwiftUI

/// A foil security seal. The colours run with the angle of the card.
struct Hologram: View {
    let initials: String
    let angle: Double

    private static let foil: [Color] = [0xFF9ECB, 0xFFE38F, 0xA9F2C2, 0x8FD6FF, 0xB9A3FF,
                                        0xFF9ECB, 0xFFE38F, 0xA9F2C2, 0x8FD6FF, 0xB9A3FF, 0xFF9ECB]
        .map(Color.init(hex:))
    private static let bands: [Color] = [0x3A2F66, 0xFFFFFF, 0x3A2F66, 0xFFFFFF, 0x3A2F66, 0xFFFFFF, 0x3A2F66]
        .map(Color.init(hex:))

    var body: some View {
        Canvas { context, size in
            let radius = size.width / 2
            let bounds = CGRect(origin: .zero, size: size)
            let centre = CGPoint(x: radius, y: radius)

            context.clip(to: Self.ring(centre: centre, radius: radius * 0.93, wave: radius * 0.036, count: 28))
            context.fill(Path(bounds), with: .color(Color(hex: 0xDFE6EE)))
            context.fill(Path(bounds), with: .conicGradient(
                Gradient(colors: Self.foil), center: centre, angle: .radians(angle * 2.2)
            ))

            var shine = context
            shine.blendMode = .softLight
            let slide = angle * size.width * 0.72
            shine.fill(Path(bounds), with: .linearGradient(
                Gradient(colors: Self.bands),
                startPoint: CGPoint(x: slide, y: 0), endPoint: CGPoint(x: size.width + slide, y: size.height)
            ))

            // Engraved lines, like the rosettes on a banknote.
            for turn in 0..<16 {
                let phase = Double(turn) * .pi / 8
                context.stroke(
                    Self.ring(centre: centre, radius: radius * 0.63, wave: radius * 0.19, count: 9, phase: phase),
                    with: .color(.ink.opacity(0.16 + 0.12 * sin(Double(turn) + angle * 6))),
                    lineWidth: 0.35
                )
            }

            let middle = radius * 0.4
            context.fill(
                Path(ellipseIn: CGRect(x: radius - middle, y: radius - middle, width: middle * 2, height: middle * 2)),
                with: .color(.white.opacity(0.45))
            )
            let letters = CGRect(x: radius * 0.6, y: radius * 0.77, width: radius * 0.8, height: radius * 0.46)
            context.fill(Lettering(text: initials, alignment: .center).path(in: letters), with: .color(.ink))
        }
        .shadow(color: .ink.opacity(0.4), radius: 1.5, y: 1)
        .accessibilityHidden(true)
    }

    private static func ring(centre: CGPoint, radius: Double, wave: Double, count: Double, phase: Double = 0) -> Path {
        Path { path in
            let points = (0...200).map { step -> CGPoint in
                let turn = Double(step) / 200 * 2 * .pi
                let reach = radius + wave * cos(count * turn + phase)
                return CGPoint(x: centre.x + cos(turn) * reach, y: centre.y + sin(turn) * reach)
            }
            path.addLines(points)
            path.closeSubpath()
        }
    }
}
