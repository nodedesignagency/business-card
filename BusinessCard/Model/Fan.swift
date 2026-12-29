import Foundation

/// Where a card sits, relative to the centre of the stage. All sizes are in artwork points.
struct Placement: Equatable, Sendable {
    var offset: CGSize
    var degrees: Double
    var scale: Double
}

/// The geometry of a hand of cards.
enum Fan {
    static let cardSize = CGSize(width: 340, height: 476)

    /// Slot 0 is the front card. The rest open out behind it, to the right.
    static func placement(slot: Int) -> Placement {
        let depth = Double(slot)
        return Placement(
            offset: CGSize(width: -16 + depth * 14, height: -depth * 5),
            degrees: -3 + depth * 6,
            scale: 1 - depth * 0.03
        )
    }

    /// Before the deal, the cards wait below the screen.
    static func undealt(slot: Int) -> Placement {
        Placement(offset: CGSize(width: 0, height: 1100), degrees: Double(slot) * 22 - 40, scale: 1)
    }

    /// The front card while it is being handed over, and where the others drop to.
    static func handedOver(slot: Int) -> Placement {
        slot == 0
            ? Placement(offset: .zero, degrees: 0, scale: 1.1)
            : Placement(offset: CGSize(width: Double(slot - 2) * 120, height: 1100), degrees: Double(slot) * 14, scale: 0.9)
    }

    /// How far a flick has to be heading, from where the card was picked up, to count as a throw.
    static let throwThreshold = 150.0

    static func isThrow(predicted: CGSize) -> Bool {
        hypot(predicted.width, predicted.height) > throwThreshold
    }

    /// The point where a thrown card just clears the deck, so it can slip underneath
    /// without cutting through the cards on top.
    static func exit(toward direction: CGSize) -> CGSize {
        let length = hypot(direction.width, direction.height)
        guard length > 0 else { return CGSize(width: -cardSize.width * 1.12, height: 0) }
        let unit = CGSize(width: direction.width / length, height: direction.height / length)
        let reach = min(
            cardSize.width * 1.12 / max(abs(unit.width), 0.001),
            cardSize.height * 1.06 / max(abs(unit.height), 0.001)
        )
        return CGSize(width: unit.width * reach, height: unit.height * reach)
    }

    /// A dragged card swings around the finger: held by the top it trails one way, by the bottom the other.
    static func swing(translation: CGSize, heldAbove: Bool) -> Double {
        let degrees = translation.width * 0.045
        return max(-16, min(16, heldAbove ? degrees : -degrees))
    }
}
