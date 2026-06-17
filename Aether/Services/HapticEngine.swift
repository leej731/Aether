//
//  HapticEngine.swift
//  Aether
//
//  Thin wrapper over UIFeedbackGenerator + CoreHaptics for the precise tactile
//  cues required by the gestural UX (Section 2):
//    • 15ms medium pulse at the pull-to-create threshold (2A)
//    • dual-point light feedback when a pinch-insert gap completes (2C)
//    • success thud on completion, rigid crack on shatter-delete (2B)
//

import UIKit
import CoreHaptics

@MainActor
public final class HapticEngine {
    public static let shared = HapticEngine()

    private var engine: CHHapticEngine?

    private init() {
        prepareCoreHaptics()
    }

    private func prepareCoreHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        try? engine?.start()
    }

    /// 15ms crisp medium pulse — fired exactly at the 120px pull threshold (2A).
    public func pullThresholdPulse() {
        guard let engine else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            return
        }
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
            ],
            relativeTime: 0,
            duration: Aether.Haptics.pullPulseDuration   // 0.015s
        )
        if let pattern = try? CHHapticPattern(events: [event], parameters: []) {
            try? engine.makePlayer(with: pattern).start(atTime: 0)
        }
    }

    /// Two soft light taps for the pinch-to-insert subtask creation (2C).
    public func dualPointInsert() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            gen.impactOccurred()
        }
    }

    public func completionSuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    public func shatterDelete() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
    }

    public func ripple() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
}
