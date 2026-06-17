//
//  MotionManager.swift
//  Aether
//
//  Publishes normalized device-tilt telemetry from the gyroscope/attitude
//  sensor. Consumed by the Liquid Glass surfaces to drive specular highlight
//  parallax (Section 1A — "simulating a physical 3D glass sheet floating
//  15mm above the canvas").
//

import Foundation
import CoreMotion
import Observation

@Observable
@MainActor
public final class MotionManager {

    /// Normalized tilt in [-1, 1] for x (roll) and y (pitch).
    public private(set) var tilt: SIMD2<Float> = .zero

    private let manager = CMMotionManager()
    private let queue = OperationQueue()

    public init() {}

    public func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0   // 60Hz to match render
        manager.startDeviceMotionUpdates(to: queue) { [weak self] motion, _ in
            guard let self, let motion else { return }
            // Clamp attitude to a comfortable parallax range (~±0.5 rad).
            let roll  = Float(max(min(motion.attitude.roll  / 0.5, 1), -1))
            let pitch = Float(max(min(motion.attitude.pitch / 0.5, 1), -1))
            Task { @MainActor in
                // Low-pass filter for buttery, non-jittery glass motion.
                let smoothing: Float = 0.12
                self.tilt = SIMD2<Float>(
                    self.tilt.x + (roll  - self.tilt.x) * smoothing,
                    self.tilt.y + (pitch - self.tilt.y) * smoothing
                )
            }
        }
    }

    public func stop() {
        manager.stopDeviceMotionUpdates()
    }
}
