import SwiftUI

/// Each suit is one side of the person: who they are, what they do, where and when, how to reach them.
enum Suit: Int, CaseIterable, Identifiable, Sendable {
    case hearts, diamonds, clubs, spades

    var id: Self { self }

    var title: String {
        switch self {
        case .hearts: "Hello"
        case .diamonds: "Skills"
        case .clubs: "Where and when"
        case .spades: "Contact"
        }
    }

    var palette: Palette {
        switch self {
        case .hearts:
            Palette(table: Color(hex: 0xC20F2B), stock: Color(hex: 0xFFC4DD), pip: Color(hex: 0xC20F2B),
                    yourEnd: Color(hex: 0xE3202E), theirEnd: Color(hex: 0x2A3BEB))
        case .diamonds:
            Palette(table: Color(hex: 0xF07A00), stock: Color(hex: 0xFFE9B8), pip: Color(hex: 0xD9480F),
                    yourEnd: Color(hex: 0xFFB000), theirEnd: Color(hex: 0xE3202E))
        case .clubs:
            Palette(table: Color(hex: 0x0A5C36), stock: Color(hex: 0xD3F0C4), pip: Color(hex: 0x0A5C36),
                    yourEnd: Color(hex: 0x12874A), theirEnd: Color(hex: 0xFFC4DD))
        case .spades:
            Palette(table: Color(hex: 0x1A25B0), stock: Color(hex: 0xCFE0FF), pip: Color(hex: 0x1A25B0),
                    yourEnd: Color(hex: 0x2A3BEB), theirEnd: Color(hex: 0xFFB000))
        }
    }
}

struct Palette: Equatable, Sendable {
    /// The screen behind the deck.
    var table: Color
    /// The card itself: border and corner index.
    var stock: Color
    /// The corner index and its pip.
    var pip: Color
    /// The end of the card that starts the right way up, and the end facing across the table.
    var yourEnd: Color
    var theirEnd: Color
}

extension Color {
    static let ink = Color(hex: 0x1B1420)

    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// The suit symbols, drawn on a 100 by 100 grid.
struct Pip: Shape {
    let suit: Suit

    func path(in rect: CGRect) -> Path {
        var path = Path()

        func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        func move(_ x: Double, _ y: Double) { path.move(to: point(x, y)) }
        func curve(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ x: Double, _ y: Double) {
            path.addCurve(to: point(x, y), control1: point(x1, y1), control2: point(x2, y2))
        }

        switch suit {
        case .hearts:
            move(50, 91)
            curve(17, 67, 5, 49, 5, 31)
            curve(5, 16, 16, 7, 28, 7)
            curve(38, 7, 46, 13, 50, 23)
            curve(54, 13, 62, 7, 72, 7)
            curve(84, 7, 95, 16, 95, 31)
            curve(95, 49, 83, 67, 50, 91)
        case .diamonds:
            move(50, 3)
            curve(58, 21, 70, 37, 86, 50)
            curve(70, 63, 58, 79, 50, 97)
            curve(42, 79, 30, 63, 14, 50)
            curve(30, 37, 42, 21, 50, 3)
        case .clubs:
            for centre in [point(50, 27), point(27, 58), point(73, 58)] {
                path.addEllipse(in: CGRect(x: centre.x - 21, y: centre.y - 21, width: 42, height: 42))
            }
            path.addEllipse(in: CGRect(x: 36, y: 36, width: 28, height: 28))
            let stem = Path { stem in
                stem.move(to: point(46, 50))
                stem.addLine(to: point(45, 70))
                stem.addCurve(to: point(33, 95), control1: point(44, 82), control2: point(40, 90))
                stem.addLine(to: point(67, 95))
                stem.addCurve(to: point(55, 70), control1: point(60, 90), control2: point(56, 82))
                stem.addLine(to: point(54, 50))
                stem.closeSubpath()
            }
            path = path.union(stem)
        case .spades:
            move(50, 5)
            curve(57, 20, 93, 37, 93, 60)
            curve(93, 74, 83, 82, 72, 82)
            curve(64, 82, 58, 78, 54, 71)
            curve(55, 82, 59, 90, 67, 95)
            path.addLine(to: point(33, 95))
            curve(41, 90, 45, 82, 46, 71)
            curve(42, 78, 36, 82, 28, 82)
            curve(17, 82, 7, 74, 7, 60)
            curve(7, 37, 43, 20, 50, 5)
        }
        path.closeSubpath()

        let side = min(rect.width, rect.height)
        return path.applying(
            CGAffineTransform(translationX: rect.midX - side / 2, y: rect.midY - side / 2)
                .scaledBy(x: side / 100, y: side / 100)
        )
    }
}
