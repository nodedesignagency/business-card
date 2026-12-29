import Observation
import SwiftUI

/// One card's live state. Each card is its own object, so dragging one doesn't redraw the others.
@MainActor
@Observable
final class Card: Identifiable {
    let suit: Suit

    /// Movement added on top of the card's place in the fan.
    var offset = CGSize.zero
    var swing = 0.0
    /// Where the finger is on the card, each axis from -1 to 1. `nil` when nobody is touching it.
    var touch: CGPoint?

    /// Each half turn swaps which end of the card reads the right way up.
    var halfTurns = 0
    var isDealt = false
    var isFaceUp = false
    /// In the air above the deck, on its way out.
    var isAirborne = false

    nonisolated var id: Suit { suit }
    var isTurned: Bool { !halfTurns.isMultiple(of: 2) }

    init(suit: Suit) {
        self.suit = suit
    }
}

@MainActor
@Observable
final class Deck {
    let cards = Suit.allCases.map { Card(suit: $0) }

    private(set) var frontIndex = 0
    private(set) var isHandedOver = false
    /// Who the QR side faces when there is no motion hardware to decide it.
    var isTurnedToThem = false

    /// Counts drive the haptics.
    private(set) var throwCount = 0
    private(set) var turnCount = 0

    /// True once the current touch has travelled far enough to be a drag, so it can't also be a tap.
    @ObservationIgnored var isDragging = false
    @ObservationIgnored var reduceMotion = false

    var front: Card { cards[frontIndex] }

    func slot(of card: Card) -> Int {
        let index = cards.firstIndex { $0 === card } ?? 0
        return (index - frontIndex + cards.count) % cards.count
    }

    // MARK: Dealing

    func deal() async {
        guard cards.contains(where: { !$0.isDealt }) else { return }

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.3)) {
                for card in cards {
                    card.isDealt = true
                    card.isFaceUp = true
                }
            }
            return
        }

        for card in cards.reversed() {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.8)) { card.isDealt = true }
            try? await Task.sleep(for: .milliseconds(95))
        }
        try? await Task.sleep(for: .milliseconds(260))
        for card in cards {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.78)) { card.isFaceUp = true }
            try? await Task.sleep(for: .milliseconds(70))
        }
        await peek()
    }

    /// A small nudge that shows there is another card underneath.
    private func peek() async {
        try? await Task.sleep(for: .milliseconds(900))
        let card = front
        guard card.touch == nil, throwCount == 0, turnCount == 0, !isHandedOver else { return }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.9)) {
            card.offset = CGSize(width: -46, height: 0)
            card.swing = -4
        }
        try? await Task.sleep(for: .milliseconds(300))
        guard card.touch == nil, !card.isAirborne else { return }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            card.offset = .zero
            card.swing = 0
        }
    }

    // MARK: Throwing

    func release(_ card: Card, predicted: CGSize) {
        if card === front, !isHandedOver, Fan.isThrow(predicted: predicted) {
            throwFront(toward: predicted)
        } else {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                card.offset = .zero
                card.swing = 0
                card.touch = nil
            }
        }
    }

    /// Sends the front card out past the edge of the deck, then slips it in at the bottom.
    func throwFront(toward direction: CGSize = CGSize(width: -1, height: 0.12)) {
        let card = front
        guard !card.isAirborne else { return }
        throwCount += 1

        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.25)) {
                card.offset = .zero
                card.swing = 0
                card.touch = nil
                frontIndex = (frontIndex + 1) % cards.count
            }
            return
        }

        let exit = Fan.exit(toward: direction)
        card.isAirborne = true
        withAnimation(.spring(response: 0.34, dampingFraction: 0.92), completionCriteria: .logicallyComplete) {
            card.offset = exit
            card.swing = exit.width < 0 ? -20 : 20
            card.touch = nil
            frontIndex = (frontIndex + 1) % cards.count
        } completion: {
            card.isAirborne = false
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                card.offset = .zero
                card.swing = 0
            }
        }
    }

    /// Riffles through the deck until the chosen suit is on top.
    func bring(_ suit: Suit) async {
        for _ in cards where front.suit != suit {
            throwFront()
            try? await Task.sleep(for: .milliseconds(130))
        }
    }

    // MARK: Turning and handing over

    func turn(_ card: Card) {
        guard card === front else { return }
        turnCount += 1
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.55, dampingFraction: 0.74)) {
            if isHandedOver {
                isTurnedToThem.toggle()
            } else {
                card.halfTurns += 1
            }
        }
    }

    func setHandedOver(_ handedOver: Bool) {
        guard handedOver != isHandedOver else { return }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .spring(response: 0.62, dampingFraction: 0.82)) {
            isHandedOver = handedOver
            isTurnedToThem = false
            front.isFaceUp = !handedOver
            front.offset = .zero
            front.swing = 0
        }
    }
}
