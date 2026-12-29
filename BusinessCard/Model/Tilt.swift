import CoreMotion
import Observation

/// Publishes how the phone is being held. Stays at rest where there is no motion hardware, such as the Simulator.
@MainActor
@Observable
final class Tilt {
    private(set) var lean = CGSize.zero
    private(set) var reader = Attitude.Reader.you

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var attitude = Attitude()

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    /// Runs until the surrounding task is cancelled.
    func follow() async {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 60
        manager.startDeviceMotionUpdates()
        defer { manager.stopDeviceMotionUpdates() }

        while !Task.isCancelled {
            if let gravity = manager.deviceMotion?.gravity {
                attitude.update(gravityX: gravity.x, gravityY: gravity.y)
                lean = attitude.lean
                if reader != attitude.reader { reader = attitude.reader }
            }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }
}
