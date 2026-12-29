import SwiftUI

/// Text on the cards is artwork: it keeps its size, and the whole card scales to fit the screen.
extension Font {
    static func display(_ size: CGFloat) -> Font { .custom("DelaGothicOne-Regular", fixedSize: size) }
    static func body(_ size: CGFloat) -> Font { .custom("FamiljenGrotesk-Medium", fixedSize: size) }
    static func bold(_ size: CGFloat) -> Font { .custom("FamiljenGrotesk-Bold", fixedSize: size) }
}

extension View {
    /// Places a view by its top left corner inside a card end.
    func at(_ x: CGFloat, _ y: CGFloat) -> some View {
        offset(x: x, y: y)
    }
}

/// Large lettering set in a line box as tall as the type size. The font carries a lot of
/// built-in space above and below, which would otherwise push everything around it.
struct Lettering: View {
    let text: String
    let size: CGFloat
    var width: CGFloat?
    var alignment: Alignment = .leading

    var body: some View {
        Text(verbatim: text)
            .font(.display(size))
            .lineLimit(1)
            .minimumScaleFactor(0.35)
            .frame(width: width, height: size * 1.46, alignment: alignment)
            .fixedSize(horizontal: width == nil, vertical: true)
            .frame(height: size)
    }
}
