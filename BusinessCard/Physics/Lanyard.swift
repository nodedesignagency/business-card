import CoreMotion
import Observation
import SwiftUI

/// Runs the rig in step with the display, and feeds it gravity from the phone.
@MainActor
@Observable
final class Lanyard {
    /// Which side is, or is about to be, facing you.
    private(set) var isShowingBack = false
    private(set) var turnCount = 0
    /// True once a touch has travelled far enough to be a drag, so it can't also press a link.
    private(set) var isDragging = false

    @ObservationIgnored var reduceMotion = false
    @ObservationIgnored private var rig = Rig()
    @ObservationIgnored private var clock: Date?
    @ObservationIgnored private var unspent = 0.0
    @ObservationIgnored private let motion = CMMotionManager()

    private static let step = 1.0 / 240

    /// Moves time forward and returns where everything is. Asking twice for the same moment is harmless.
    func rig(at date: Date, in size: CGSize) -> Rig {
        rig.fit(size, settled: reduceMotion)
        // After a pause, such as a trip to another app, pick up where it left off instead of catching up.
        unspent += min(max(date.timeIntervalSince(clock ?? date), 0), 0.05)
        clock = date

        if !reduceMotion, let gravity = motion.deviceMotion?.gravity {
            rig.down = Rig.down(gravityX: gravity.x, gravityY: gravity.y)
        }
        while unspent >= Self.step {
            if !reduceMotion { rig.step(Self.step) }
            unspent -= Self.step
        }
        return rig
    }

    func followGravity() {
        guard motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1 / 60
        motion.startDeviceMotionUpdates()
    }

    func stopFollowingGravity() {
        motion.stopDeviceMotionUpdates()
    }

    // MARK: Handling the card

    func touch(_ value: DragGesture.Value) {
        let finger = Vector(value.location.x, value.location.y)
        if rig.grab == nil { rig.take(at: Vector(value.startLocation.x, value.startLocation.y)) }
        rig.grab?.finger = finger

        if !isDragging, hypot(value.translation.width, value.translation.height) > 8 {
            isDragging = true
            rig.press = nil
        }
    }

    /// Lets go. A fast sideways flick spins the card round.
    func release(speed: Double) {
        let wasDragging = isDragging
        rig.grab = nil
        rig.press = nil
        if wasDragging, abs(speed) > 900 {
            turn(by: speed > 0 ? 1 : -1, push: min(abs(speed) * 0.004, 9))
        }
        guard wasDragging else { return }
        // Links stay off until this touch has fully ended.
        Task {
            try? await Task.sleep(for: .milliseconds(60))
            if rig.grab == nil { isDragging = false }
        }
    }

    /// Swings the card a little when you come back to the app.
    func greet() {
        if !reduceMotion { rig.nudge() }
    }

    func turn(by turns: Int, push: Double = 3) {
        rig.turn(by: turns, push: push, animated: !reduceMotion)
        isShowingBack = !rig.halfTurns.isMultiple(of: 2)
        turnCount += 1
    }
}
