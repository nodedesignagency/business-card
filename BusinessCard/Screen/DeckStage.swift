import SwiftUI

/// Sizes the deck to the space it is given and stacks the cards.
struct DeckStage: View {
    let profile: Profile
    let code: QRCode?
    let deck: Deck
    let tilt: Tilt

    var body: some View {
        GeometryReader { proxy in
            let fit = min(
                proxy.size.width * 0.75 / Fan.cardSize.width,
                proxy.size.height * 0.88 / Fan.cardSize.height,
                1
            )
            ZStack {
                ForEach(deck.cards) { card in
                    DeckCard(card: card, profile: profile, code: code, deck: deck, tilt: tilt, stageSize: proxy.size, fit: fit)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .coordinateSpace(.named(DeckCard.stage))
        }
    }
}

private struct DeckCard: View {
    static let stage = "stage"

    let card: Card
    let profile: Profile
    let code: QRCode?
    let deck: Deck
    let tilt: Tilt
    let stageSize: CGSize
    let fit: CGFloat

    @GestureState private var isTouching = false

    var body: some View {
        let slot = deck.slot(of: card)
        let isFront = slot == 0
        let place = placement(slot: slot)
        let turn = Angle.degrees(turnDegrees(isFront: isFront))
        let flip = card.isFaceUp ? 0.0 : 180.0

        ZStack {
            // The shadow stays below the card however the card is turned.
            Flip(degrees: flip) { shadowPlate } back: { shadowPlate }
                .rotationEffect(turn)
                .shadow(color: .black.opacity(isFront ? 0.34 : 0.16), radius: isFront ? 22 : 8, y: isFront ? 20 : 5)

            Flip(degrees: flip) {
                CardFace(
                    suit: card.suit,
                    profile: profile,
                    isTurned: card.isTurned,
                    gaze: Gaze(card: card, tilt: tilt),
                    canTap: { isFront && !deck.isDragging }
                )
                .overlay(Glare(card: card, tilt: tilt))
            } back: {
                CardBack(suit: card.suit, profile: profile, code: code, isOpen: isFront && deck.isHandedOver)
            }
            .rotationEffect(turn)
        }
        .frame(width: Fan.cardSize.width, height: Fan.cardSize.height)
        .modifier(Leaning(card: card, tilt: tilt, isActive: isFront))
        .contentShape(.rect(cornerRadius: CardShape.radius))
        .gesture(tapToTurn)
        .simultaneousGesture(drag)
        .onChange(of: isTouching) {
            // The system can take a touch away mid-drag, in which case onEnded never runs.
            if !isTouching, card.touch != nil { deck.release(card, predicted: .zero) }
        }
        .animation(.spring(response: 0.7, dampingFraction: 0.78), value: tilt.reader)
        .rotationEffect(.degrees(place.degrees + card.swing))
        .scaleEffect(place.scale * fit)
        .offset(x: place.offset.width * fit + card.offset.width * fit,
                y: place.offset.height * fit + card.offset.height * fit)
        .zIndex(card.isAirborne ? 10 : Double(-slot))
        .allowsHitTesting(isFront && !card.isAirborne)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(card.suit.title)
        .accessibilityIdentifier("card-\(card.suit)")
        .accessibilityHidden(!isFront)
        .accessibilityAction(named: "Next card") { deck.throwFront() }
        .accessibilityAction(named: "Turn card around") { deck.turn(card) }
    }

    private var shadowPlate: some View {
        RoundedRectangle(cornerRadius: CardShape.radius)
            .fill(Color.ink)
            .padding(2)
    }

    private func placement(slot: Int) -> Placement {
        if !card.isDealt { return Fan.undealt(slot: slot) }
        return deck.isHandedOver ? Fan.handedOver(slot: slot) : Fan.placement(slot: slot)
    }

    private func turnDegrees(isFront: Bool) -> Double {
        guard isFront, deck.isHandedOver else { return Double(card.halfTurns) * 180 }
        // Measured from the nearest upright turn, so the code never spins further than it has to.
        let upright = Double(card.halfTurns - card.halfTurns % 2) * 180
        let facesThem = (tilt.reader == .them) != deck.isTurnedToThem
        return upright + (facesThem ? 180 : 0)
    }

    /// Pressing and holding is for tilting the card, so letting go of a hold doesn't turn it.
    private var tapToTurn: some Gesture {
        LongPressGesture(minimumDuration: 0.35)
            .exclusively(before: TapGesture())
            .onEnded { result in
                if case .second = result, !deck.isDragging { deck.turn(card) }
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.stage))
            .updating($isTouching) { _, isTouching, _ in isTouching = true }
            .onChanged { value in
                let travel = hypot(value.translation.width, value.translation.height)
                if card.touch == nil {
                    deck.isDragging = false
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { card.touch = touchPoint(value) }
                }
                if travel > 10 { deck.isDragging = true }
                guard deck.isDragging, !deck.isHandedOver else { return }

                // A spring this tight stays under the finger, but catches a card that was already
                // moving without a jump, and hands its speed on to the next spring on release.
                withAnimation(.interactiveSpring(response: 0.08, dampingFraction: 1, blendDuration: 0)) {
                    let moved = inArtwork(value.translation)
                    card.offset = moved
                    card.swing = Fan.swing(translation: moved, heldAbove: (card.touch?.y ?? 0) < 0)
                }
            }
            .onEnded { value in
                if deck.isDragging {
                    deck.release(card, predicted: inArtwork(value.predictedEndTranslation))
                } else {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { card.touch = nil }
                }
            }
    }

    private func inArtwork(_ size: CGSize) -> CGSize {
        CGSize(width: size.width / fit, height: size.height / fit)
    }

    /// Where the finger landed on the card, from -1 to 1 on each axis.
    private func touchPoint(_ value: DragGesture.Value) -> CGPoint {
        let x = (value.startLocation.x - stageSize.width / 2) / (Fan.cardSize.width * fit / 2)
        let y = (value.startLocation.y - stageSize.height / 2) / (Fan.cardSize.height * fit / 2)
        return CGPoint(x: max(-1, min(1, x)), y: max(-1, min(1, y)))
    }
}

/// Tips the card away from the finger pressing on it, and against the lean of the phone.
private struct Leaning: ViewModifier {
    let card: Card
    let tilt: Tilt
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let lean = isActive && !reduceMotion ? self.lean : .zero
        content
            .rotation3DEffect(.degrees(lean.width), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .rotation3DEffect(.degrees(-lean.height), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
    }

    private var lean: CGSize {
        CGSize(
            width: (card.touch?.x ?? 0) * 13 - tilt.lean.width * 16,
            height: (card.touch?.y ?? 0) * 10 + tilt.lean.height * 14
        )
    }
}

/// A band of light that slides across the card as it leans.
private struct Glare: View {
    let card: Card
    let tilt: Tilt

    var body: some View {
        let x = (card.touch?.x ?? 0) * 0.5 - tilt.lean.width * 0.8
        let y = (card.touch?.y ?? 0) * 0.35 + tilt.lean.height * 0.6
        let sign: CGFloat = card.isTurned ? -1 : 1
        let shift = 0.5 - (x + y) * sign

        LinearGradient(
            stops: [
                .init(color: .white.opacity(0), location: 0.3),
                .init(color: .white.opacity(0.3), location: 0.47),
                .init(color: .white.opacity(0.3), location: 0.53),
                .init(color: .white.opacity(0), location: 0.7),
            ],
            startPoint: UnitPoint(x: shift - 0.7, y: 0),
            endPoint: UnitPoint(x: shift + 0.7, y: 1)
        )
        .opacity(min(1, (abs(x) + abs(y)) * 2.2))
        .clipShape(.rect(cornerRadius: CardShape.radius))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Two sides of one card. The visible side swaps at the halfway point, edge on.
private struct Flip<Front: View, Back: View>: View, Animatable {
    var degrees: Double
    @ViewBuilder var front: Front
    @ViewBuilder var back: Back

    nonisolated var animatableData: Double {
        get { degrees }
        set { degrees = newValue }
    }

    var body: some View {
        ZStack {
            front
                .opacity(degrees < 90 ? 1 : 0)
                .allowsHitTesting(degrees < 90)
            back
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(degrees < 90 ? 0 : 1)
                .allowsHitTesting(degrees >= 90)
        }
        .rotation3DEffect(.degrees(degrees), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
    }
}
