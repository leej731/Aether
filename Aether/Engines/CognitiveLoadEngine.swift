//
//  CognitiveLoadEngine.swift
//  Aether
//
//  Maps the user's live workload density to the background mesh color/energy
//  state defined in Section 1A.
//
//      Low load   (0–3 active tasks):  cerulean #007AFF + emerald #34C759 @ 0.05Hz
//      High load  (8+ active OR any overdue): amber #FF9500 + crimson #FF3B30 @ 0.15Hz
//
//  The transition between states is interpolated smoothly over 1.5s and is
//  consumed by the Metal mesh shader (`fluidMesh`) via `MeshUniforms`.
//

import SwiftUI
import Observation

/// Discrete cognitive-load buckets.
public enum CognitiveLoad: Equatable, Sendable {
    case calm        // 0–3 active tasks, no overdue
    case neutral     // 4–7 active tasks
    case intense     // 8+ active tasks OR any overdue item

    /// Continuous parameter [0,1] handed to the shader. Calm=0, intense=1.
    public var energy: Double {
        switch self {
        case .calm:    return 0.0
        case .neutral: return 0.5
        case .intense: return 1.0
        }
    }

    /// Mesh blob morph frequency in Hz (Section 1A).
    public var morphFrequency: Double {
        switch self {
        case .calm:    return 0.05
        case .neutral: return 0.10
        case .intense: return 0.15
        }
    }
}

@Observable
@MainActor
public final class CognitiveLoadEngine {

    /// The currently displayed load (animated target).
    public private(set) var load: CognitiveLoad = .calm

    /// Interpolated energy actually fed to the shader this frame.
    public private(set) var renderedEnergy: Double = 0.0

    /// Spec palette.
    public struct Palette {
        public var primary: Color
        public var secondary: Color
    }

    public let calmPalette = Palette(primary: Color(hex: "#007AFF"),
                                     secondary: Color(hex: "#34C759"))
    public let intensePalette = Palette(primary: Color(hex: "#FF9500"),
                                        secondary: Color(hex: "#FF3B30"))

    /// 1.5s smooth morph between load states (Section 1A).
    public static let transitionDuration: Double = 1.5

    public init() {}

    /// Recomputes load from the live task set and animates the transition.
    public func recompute(activeTaskCount: Int, hasOverdue: Bool) {
        let newLoad: CognitiveLoad
        if hasOverdue || activeTaskCount >= 8 {
            newLoad = .intense
        } else if activeTaskCount >= 4 {
            newLoad = .neutral
        } else {
            newLoad = .calm
        }

        guard newLoad != load else { return }
        load = newLoad
        withAnimation(.easeInOut(duration: Self.transitionDuration)) {
            renderedEnergy = newLoad.energy
        }
    }

    /// Linearly interpolated palette for the current rendered energy.
    public var currentPalette: Palette {
        Palette(
            primary: calmPalette.primary.blended(to: intensePalette.primary, fraction: renderedEnergy),
            secondary: calmPalette.secondary.blended(to: intensePalette.secondary, fraction: renderedEnergy)
        )
    }

    public var currentFrequency: Double {
        load.morphFrequency
    }
}
