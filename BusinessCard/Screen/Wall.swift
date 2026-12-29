import SwiftUI

/// A painted wall with afternoon light coming through a window.
struct Wall: View {
    var body: some View {
        ZStack {
            Color.wall

            EllipticalGradient(
                colors: [.white.opacity(0.44), .white.opacity(0)],
                center: UnitPoint(x: 0.22, y: 0.12), startRadiusFraction: 0, endRadiusFraction: 0.78
            )
            EllipticalGradient(
                colors: [Color(hex: 0x143055).opacity(0.4), Color(hex: 0x143055).opacity(0)],
                center: UnitPoint(x: 0.9, y: 1.05), startRadiusFraction: 0, endRadiusFraction: 0.72
            )

            WindowLight()
                .fill(.white)
                .blur(radius: 9)
                .opacity(0.62)
                .blendMode(.softLight)

            Image("Grain")
                .resizable(resizingMode: .tile)
                .blendMode(.overlay)
                .opacity(0.42)
        }
        .drawingGroup()
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Nine panes, slanted the way low sun throws them.
private struct WindowLight: Shape {
    func path(in rect: CGRect) -> Path {
        let frame = rect.insetBy(dx: -rect.width * 0.2, dy: -rect.height * 0.2)
        var panes = Path()
        for column in 0..<3 {
            for row in 0..<3 {
                panes.addRect(CGRect(
                    x: frame.width * (0.22 + Double(column) * 0.21) - frame.width / 2,
                    y: frame.height * (0.12 + Double(row) * 0.24) - frame.height / 2,
                    width: frame.width * 0.185, height: frame.height * 0.215
                ))
            }
        }
        let slant = CGAffineTransform(a: 1, b: 0, c: -tan(14 * .pi / 180), d: 1, tx: 0, ty: 0)
        let turn = CGAffineTransform(rotationAngle: 17 * .pi / 180)
        let place = CGAffineTransform(translationX: rect.midX, y: rect.midY)
        return panes.applying(slant.concatenating(turn).concatenating(place))
    }
}
