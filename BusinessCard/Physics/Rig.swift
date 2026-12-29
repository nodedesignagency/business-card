import Foundation

typealias Vector = SIMD2<Double>

extension SIMD2<Double> {
    var length: Double { (x * x + y * y).squareRoot() }
}

/// A strap hanging from the top of the screen with a stiff card on the end of it.
///
/// Each point remembers where it was a step ago, so its speed is implied (Verlet integration).
/// The strap can go slack but not stretch, and the card is two points held a fixed distance apart.
struct Rig: Sendable {
    struct Particle: Sendable {
        var position: Vector
        var previous: Vector

        init(_ position: Vector) {
            self.position = position
            previous = position
        }
    }

    /// A finger holding the card, `along` its length (0 at the slot) and `across` it in points.
    struct Grab: Sendable {
        var along: Double
        var across: Double
        var finger: Vector
    }

    static let cardSize = CGSize(width: 300, height: 476)
    /// The slot the strap passes through, measured from the top left of the card.
    static let slot = CGPoint(x: 150, y: 27)
    private static let cardLength = 300.0

    private(set) var size = CGSize.zero
    private(set) var scale = 1.0
    private(set) var strapLength = 0.0

    private(set) var strap: [Particle] = []
    private var foot = Particle(.zero)
    private var anchorHeight = 0.0
    private var anchorSpeed = 0.0
    /// A beat before the entrance, so it isn't lost behind the app's opening zoom.
    private var pause = 0.0
    var grab: Grab?

    /// Which way is down, as a unit vector in screen space.
    var down = Vector(0, 1)
    /// Where the finger presses on the card, each axis from -1 to 1. Tips the card slightly.
    var press: Vector?

    /// Rotation around the strap, in radians. Whole half turns show the front or the back.
    private(set) var yaw = 0.0
    /// Rotation about the slot, in radians: the bottom of the card swinging towards you (positive) or away.
    private(set) var pitch = 0.0
    private var yawSpeed = 0.0
    private var pitchSpeed = 0.0
    private(set) var halfTurns = 0

    var hook: Vector { strap.last?.position ?? .zero }

    /// The card's lean from upright, in radians, clockwise.
    var lean: Double {
        let along = foot.position - hook
        return atan2(-along.x, along.y)
    }

    // MARK: Setting up

    /// Fits the rig to the screen. The first call puts the card out of sight above the top edge,
    /// folded up flat, ready to drop in and swing open.
    mutating func fit(_ newSize: CGSize, settled: Bool) {
        guard newSize != size, newSize.width > 0, newSize.height > 0 else { return }
        size = newSize
        scale = min(newSize.width * 0.815 / Self.cardSize.width, (newSize.height - 200) / Self.cardSize.height, 1.2)
        // Centred where there's room. On short screens it hangs higher, clear of the button below.
        let cardHeight: Double = Self.cardSize.height * scale
        let centred: Double = (newSize.height - cardHeight) / 2
        let clearOfButton: Double = newSize.height - 116 - cardHeight
        strapLength = max(84, min(centred, clearOfButton)) + Self.slot.y * scale

        guard strap.isEmpty || settled else { return }
        anchorHeight = settled ? 0 : -(strapLength + 100)
        anchorSpeed = 0
        pause = settled ? 0 : 0.3
        pitch = settled ? 0 : 1.5
        pitchSpeed = 0
        let top = Vector(newSize.width / 2, anchorHeight)
        let hang = settled ? Vector(0, 1) : Vector(sin(0.14), cos(0.14))
        strap = (0..<8).map { Particle(top + hang * (strapLength * Double($0) / 7)) }
        foot = Particle(top + hang * (strapLength + Self.cardLength * scale))
        // Slightly turned, so it straightens up to face you as it opens.
        yaw = settled ? Double(halfTurns) * .pi : -0.5
        yawSpeed = 0
    }

    // MARK: Handling

    mutating func take(at point: Vector) {
        let axis = (foot.position - hook) / (Self.cardLength * scale)
        let reach = point - hook
        let along = reach.x * axis.x + reach.y * axis.y
        let across = reach.y * axis.x - reach.x * axis.y
        grab = Grab(along: along / (Self.cardLength * scale), across: across, finger: point)
        press = Vector(
            min(max(-across / (150 * scale), -1), 1),
            min(max((along - 200 * scale) / (238 * scale), -1), 1)
        )
    }

    /// Turns the card over, one half turn per unit. `push` is how hard it is spun.
    mutating func turn(by turns: Int, push: Double = 3, animated: Bool = true) {
        halfTurns += turns
        if animated {
            yawSpeed += Double(turns) * push
        } else {
            yaw = Double(halfTurns) * .pi
            yawSpeed = 0
        }
    }

    /// A light push from in front, to show it's alive.
    mutating func nudge() {
        pitchSpeed -= 2.6
        foot.previous.x -= 1.4
    }

    // MARK: Moving

    mutating func step(_ dt: Double) {
        guard let last = strap.indices.last else { return }
        guard pause <= 0 else {
            pause -= dt
            return
        }

        if anchorHeight < 0 {
            anchorSpeed += 3000 * dt
            anchorHeight = min(0, anchorHeight + anchorSpeed * dt)
        }
        let anchor = Vector(size.width / 2, anchorHeight)

        let drag = exp(-(grab == nil ? 1.6 : 5) * dt)
        let pull = down * (3400 * dt * dt)
        for index in strap.indices.dropFirst() { Self.advance(&strap[index], drag: drag, pull: pull) }
        Self.advance(&foot, drag: drag, pull: pull)

        let link = strapLength / Double(last)
        let cardLength = Self.cardLength * scale
        for _ in 0..<14 {
            strap[0].position = anchor
            if let grab { follow(grab, cardLength: cardLength) }
            for index in 0..<last {
                var upper = strap[index].position
                var lower = strap[index + 1].position
                guard (lower - upper).length > link else { continue }
                // The card is far heavier than the strap, so the strap does most of the moving.
                Self.hold(&upper, &lower, apart: link, give: index == 0 ? 0 : 1, index == last - 1 ? 0.12 : 1)
                strap[index].position = upper
                strap[index + 1].position = lower
            }
            Self.hold(&strap[last].position, &foot.position, apart: cardLength, give: 0.5, 0.5)
        }

        // Link by link, the heavy card would stretch the strap a long way before it caught.
        // So the strap also resists as a whole: a little give, then a hard stop.
        let reach = strap[last].position - anchor
        if reach.length > strapLength {
            let eased = reach.length + (strapLength - reach.length) * 0.12
            strap[last].position = anchor + reach * (min(eased, strapLength * 1.07) / reach.length)
        }
        let along = foot.position - strap[last].position
        foot.position = strap[last].position + along * (cardLength / max(along.length, 0.000001))

        // Swinging sideways twists the card a little, like a badge catching the air.
        let speed = (hook.x + foot.position.x - strap[last].previous.x - foot.previous.x) / 2 / dt
        let rest = Double(halfTurns) * .pi + min(max(speed * 0.00035, -0.35), 0.35) + (press?.x ?? 0) * 0.2
        yawSpeed += ((rest - yaw) * 62 - yawSpeed * 6.4) * dt
        yaw += yawSpeed * dt

        // Front to back the card is a pendulum hinged at the slot. It stays folded until the strap
        // is halfway down, then falls open towards you and swings until it settles.
        guard anchorHeight > -strapLength * 0.5 else { return }
        let level: Double = -(press?.y ?? 0) * 0.14
        let stiffness: Double = press == nil ? 24 : 190
        let friction: Double = press == nil ? 2.3 : 24
        pitchSpeed += (-stiffness * sin(pitch - level) - friction * pitchSpeed) * dt
        pitch += pitchSpeed * dt
    }

    private mutating func follow(_ grab: Grab, cardLength: Double) {
        let last = strap.count - 1
        let axis = (foot.position - hook) / cardLength
        var held: Vector = hook + (foot.position - hook) * grab.along
        held += Vector(-axis.y, axis.x) * grab.across
        let near: Double = 1 - grab.along
        let pull: Double = 0.35 / (near * near + grab.along * grab.along)
        let correction: Vector = (grab.finger - held) * pull
        strap[last].position += correction * near
        foot.position += correction * grab.along
    }

    private static func advance(_ particle: inout Particle, drag: Double, pull: Vector) {
        let velocity = (particle.position - particle.previous) * drag
        particle.previous = particle.position
        particle.position += velocity + pull
    }

    private static func hold(_ a: inout Vector, _ b: inout Vector, apart: Double, give giveA: Double, _ giveB: Double) {
        let gap = b - a
        let distance = max(gap.length, 0.000001)
        let share: Double = (distance - apart) / distance / (giveA + giveB)
        let correction: Vector = gap * share
        a += correction * giveA
        b -= correction * giveB
    }
}

extension Rig {
    /// Turns device gravity into a direction to hang in. Lying flat there is no useful "down", so the card hangs straight.
    static func down(gravityX x: Double, gravityY y: Double) -> Vector {
        let strength = (x * x + y * y).squareRoot()
        guard strength > 0.3 else { return Vector(0, 1) }
        let limit = 40 * Double.pi / 180
        let angle = min(max(atan2(x, -y), -limit), limit)
        return Vector(sin(angle), cos(angle))
    }
}
