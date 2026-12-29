import Foundation

/// Turns raw gravity readings into the two things the screen cares about:
/// how far the phone leans from the way it is normally held, and which side of the table it faces.
struct Attitude: Equatable, Sendable {
    enum Reader: Equatable, Sendable {
        case you, them
    }

    /// Lean from the resting pose, each axis from -1 to 1.
    private(set) var lean = CGSize.zero
    private(set) var reader = Reader.you

    private var rest: (x: Double, y: Double)?

    /// Gravity in device axes: `y` is -1 when the phone is upright and 0 when it lies flat.
    mutating func update(gravityX x: Double, gravityY y: Double) {
        // The resting pose follows slowly, so any comfortable grip becomes neutral after a few seconds.
        let previous = rest ?? (x, y)
        let settled = (x: previous.x + (x - previous.x) * 0.006, y: previous.y + (y - previous.y) * 0.006)
        rest = settled

        let target = CGSize(width: Self.clamp((x - settled.x) * 2.4), height: Self.clamp((y - settled.y) * 2.4))
        lean.width += (target.width - lean.width) * 0.18
        lean.height += (target.height - lean.height) * 0.18

        // Two thresholds, so the card doesn't flicker between readers near the edge.
        switch reader {
        case .you where y > -0.22: reader = .them
        case .them where y < -0.45: reader = .you
        default: break
        }
    }

    private static func clamp(_ value: Double) -> Double { max(-1, min(1, value)) }

    static func == (a: Attitude, b: Attitude) -> Bool {
        a.lean == b.lean && a.reader == b.reader
    }
}
