import SwiftUI

/// Which way the portraits look. Reads the live values lazily, so only the eyes redraw as they move.
@MainActor
struct Gaze {
    let card: Card
    let tilt: Tilt
    var isReversed = false

    var reversed: Gaze { Gaze(card: card, tilt: tilt, isReversed: !isReversed) }

    /// Each axis from -1 to 1: at the finger if there is one, otherwise wherever the phone leans.
    var direction: CGSize {
        let look = card.touch.map { CGSize(width: $0.x, height: $0.y) }
            ?? CGSize(width: tilt.lean.width, height: -tilt.lean.height)
        // A card that has been turned around carries its portraits with it.
        let sign: CGFloat = card.isTurned != isReversed ? -1 : 1
        return CGSize(width: look.width * sign, height: look.height * sign)
    }
}

/// The person, twice: at work with a pencil, and off the clock with a tulip.
/// Whoever is the right way up is awake.
struct PortraitEnd: View {
    enum Mood: String {
        case day, night
    }

    let name: String
    let mood: Mood
    let isAwake: Bool
    let gaze: Gaze

    var body: some View {
        ZStack(alignment: .topLeading) {
            Lettering(text: name.uppercased(), size: 72, width: 248, alignment: .center)
                .tracking(-2)
                .foregroundStyle(mood == .day ? Color.white : Color(hex: 0xFFC4DD))
                .at(63, 2)

            Group {
                layer("body")
                HeadLayers(mood: mood, isAwake: isAwake, gaze: gaze)
                layer("hand")
            }
            .at(0, 14)
        }
    }

    private func layer(_ part: String) -> some View {
        Image("\(mood.rawValue)-\(part)")
            .resizable()
            .frame(width: 316, height: 218)
    }
}

private struct HeadLayers: View {
    let mood: PortraitEnd.Mood
    let isAwake: Bool
    let gaze: Gaze

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBlinking = false

    var body: some View {
        let look = gaze.direction

        ZStack(alignment: .topLeading) {
            Image("\(mood.rawValue)-head")
                .resizable()
                .frame(width: 316, height: 218)
            Glasses(look: look, lids: lids)
        }
        .frame(width: 316, height: 218)
        .offset(x: look.width * 3, y: look.height * 2)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: gaze.card.touch == nil)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: isAwake)
        .task(id: isAwake) { await blink() }
    }

    /// 0 is wide open, 1 is shut. The night portrait is always a little sleepy.
    private var lids: Double {
        if !isAwake || isBlinking { return 1 }
        return mood == .day ? 0 : 0.42
    }

    private func blink() async {
        guard isAwake, !reduceMotion else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(.random(in: 2.2...5)))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.07)) { isBlinking = true }
            try? await Task.sleep(for: .milliseconds(110))
            withAnimation(.easeOut(duration: 0.12)) { isBlinking = false }
        }
    }
}

private struct Glasses: View {
    let look: CGSize
    let lids: Double

    var body: some View {
        ZStack(alignment: .topLeading) {
            lens.at(143, 98)
            lens.at(181, 98)
            Path { path in
                path.move(to: CGPoint(x: 174, y: 112))
                path.addQuadCurve(to: CGPoint(x: 182, y: 112), control: CGPoint(x: 178, y: 109))
            }
            .stroke(Color.ink, lineWidth: 4)
        }
    }

    private var lens: some View {
        ZStack {
            Circle().fill(.white)
            Circle()
                .fill(Color.ink)
                .frame(width: 13, height: 13)
                .offset(x: look.width * 6, y: look.height * 6)
            VStack(spacing: 0) {
                Color(hex: 0xFF6BA8)
                Color.ink.frame(height: lids > 0 ? 3 : 0)
            }
            .frame(height: 32)
            .offset(y: -32 + 32 * lids)
        }
        .frame(width: 32, height: 32)
        .clipShape(.circle)
        .overlay(Circle().inset(by: -2.25).strokeBorder(Color.ink, lineWidth: 4.5))
    }
}
