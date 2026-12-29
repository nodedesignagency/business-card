import CoreText
import SwiftUI

/// The print job: two inks on coloured stock, and the wall it hangs against.
extension Color {
    static let stock = Color(hex: 0xF6B6CF)
    static let red = Color(hex: 0xD8202B)
    static let ink = Color(hex: 0x21104A)
    static let wall = Color(hex: 0x84B4E4)

    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Type on the card is artwork, so it keeps its size and the whole card scales instead.
extension Font {
    static func headline(_ size: CGFloat) -> Font { .custom("LeagueGothic-Regular", fixedSize: size) }
    static func label(_ size: CGFloat) -> Font { .custom("HostGrotesk-Bold", fixedSize: size) }
}

/// Poster lettering as an outline, scaled to fill its frame by the letters themselves
/// rather than the invisible line box around them. Never stretched.
struct Lettering: Shape {
    var text: String
    var alignment: UnitPoint = .topLeading

    func path(in rect: CGRect) -> Path {
        let outline = Self.outline(of: text)
        let bounds = outline.boundingBoxOfPath
        guard bounds.width > 0, bounds.height > 0 else { return Path() }

        let scale = min(rect.width / bounds.width, rect.height / bounds.height)
        let x = rect.minX + (rect.width - bounds.width * scale) * alignment.x
        let y = rect.minY + (rect.height - bounds.height * scale) * alignment.y
        // Font outlines have their origin at the bottom left, so they are flipped on the way.
        let transform = CGAffineTransform(translationX: x, y: y)
            .scaledBy(x: scale, y: -scale)
            .translatedBy(x: -bounds.minX, y: -bounds.maxY)
        return Path(outline).applying(transform)
    }

    private static func outline(of text: String) -> CGPath {
        let font = CTFontCreateWithName("LeagueGothic-Regular" as CFString, 200, nil)
        let attributes = [kCTFontAttributeName: font] as CFDictionary
        let result = CGMutablePath()
        guard let string = CFAttributedStringCreate(nil, text as CFString, attributes) else { return result }

        for run in CTLineGetGlyphRuns(CTLineCreateWithAttributedString(string)) as? [CTRun] ?? [] {
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: 0), &positions)
            for index in 0..<count {
                guard let glyph = CTFontCreatePathForGlyph(font, glyphs[index], nil) else { continue }
                result.addPath(glyph, transform: CGAffineTransform(translationX: positions[index].x, y: positions[index].y))
            }
        }
        return result
    }
}
