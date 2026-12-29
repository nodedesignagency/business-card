import SwiftUI

/// The back of a card. Handing the card over opens the plate in the middle and builds the QR code in it.
struct CardBack: View {
    let suit: Suit
    let profile: Profile
    let code: QRCode?
    let isOpen: Bool

    var body: some View {
        let palette = suit.palette

        ZStack {
            PipPattern(suit: suit)
                .fill(palette.stock)
                .background(palette.yourEnd)
                .clipShape(.rect(cornerRadius: 16))
                .padding(12)

            plate
        }
        .frame(width: Fan.cardSize.width, height: Fan.cardSize.height)
        .background(palette.stock)
        .clipShape(.rect(cornerRadius: CardShape.radius))
        .overlay(CardShape.outline)
    }

    private var plate: some View {
        ZStack {
            RoundedRectangle(cornerRadius: isOpen ? 20 : 46)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: isOpen ? 20 : 46).strokeBorder(Color.ink, lineWidth: 2.5))
                // Sized on its own, so the hidden code can't hold the closed plate open.
                .frame(width: isOpen ? 284 : 92, height: isOpen ? 354 : 92)

            Pip(suit: suit)
                .fill(suit.palette.pip)
                .frame(width: 50, height: 50)
                .scaleEffect(isOpen ? 0.3 : 1)
                .opacity(isOpen ? 0 : 1)

            VStack(spacing: 14) {
                if let code {
                    QRShape(code: code, progress: isOpen ? 1 : 0)
                        .fill(Color.ink)
                        .frame(width: 244, height: 244)
                }
                VStack(spacing: 4) {
                    Lettering(text: profile.fullName, size: 27, width: 252, alignment: .center)
                    Text("Scan to save my contact")
                        .font(.bold(18))
                }
                .foregroundStyle(Color.ink)
            }
            .opacity(isOpen ? 1 : 0)
            .scaleEffect(isOpen ? 1 : 0.8)
        }
    }
}

/// Rows of pips, offset like a printed card back.
private struct PipPattern: Shape {
    let suit: Suit

    func path(in rect: CGRect) -> Path {
        let step = 31.6
        let size = 15.0
        let pip = Pip(suit: suit)
        var path = Path()
        for row in 0...Int(rect.height / step * 2) {
            let shift = row.isMultiple(of: 2) ? 0 : step / 2
            for column in 0...Int(rect.width / step) + 1 {
                let centre = CGPoint(x: rect.minX + Double(column) * step + shift, y: rect.minY + Double(row) * step / 2)
                path.addPath(pip.path(in: CGRect(x: centre.x - size / 2, y: centre.y - size / 2, width: size, height: size)))
            }
        }
        return path
    }
}

/// The code's modules, growing outwards from the middle as `progress` goes from 0 to 1.
private struct QRShape: Shape {
    let code: QRCode
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let module = min(rect.width, rect.height) / Double(code.size)
        let middle = Double(code.size - 1) / 2
        let furthest = hypot(middle, middle)

        for row in 0..<code.size {
            for column in 0..<code.size where code[row, column] {
                let distance = hypot(Double(row) - middle, Double(column) - middle) / furthest
                let grown = min(max((progress * 1.6 - distance * 0.6) , 0), 1)
                guard grown > 0 else { continue }
                // A hair over full size, so neighbouring modules don't show a seam.
                let side = module * grown + (grown == 1 ? 0.2 : 0)
                path.addRect(CGRect(
                    x: rect.minX + (Double(column) + 0.5) * module - side / 2,
                    y: rect.minY + (Double(row) + 0.5) * module - side / 2,
                    width: side, height: side
                ))
            }
        }
        return path
    }
}
