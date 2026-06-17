//
//  DesignTokens.swift
//  Aether
//
//  Single source of truth for the "Liquid Glass" design language (Section 1).
//  Every glassmorphic radius, blur value, stroke gradient, typography scale,
//  and physics constant referenced in the spec is declared here so views never
//  hardcode magic numbers.
//

import SwiftUI

public enum Aether {

    // MARK: - Brand palette (Section 1A)

    public enum Palette {
        public static let cerulean = Color(hex: "#007AFF")  // low load primary
        public static let emerald  = Color(hex: "#34C759")  // low load secondary / completion wash
        public static let amber    = Color(hex: "#FF9500")  // high load primary
        public static let crimson  = Color(hex: "#FF3B30")  // high load secondary / delete

        public static let canvasDark  = Color(hex: "#0A0A0F")
        public static let canvasLight = Color(hex: "#F2F2F7")
    }

    // MARK: - Glass surface metrics (Section 1A)

    public enum Glass {
        /// BackdropFilter blur radius — exactly 40px per spec.
        public static let blurRadius: CGFloat = 40

        /// Film-grain noise overlay opacity — 1.5%.
        public static let grainOpacity: Double = 0.015

        /// Card corner radius for floating glass cards / capsules.
        public static let cardCornerRadius: CGFloat = 28
        public static let capsuleCornerRadius: CGFloat = 22

        /// Micro-stroke border width — 1.0px.
        public static let borderWidth: CGFloat = 1.0

        /// Border gradient: white@0.25 (top-left) -> white@0.05 (bottom-right).
        public static let borderGradient = LinearGradient(
            colors: [Color.white.opacity(0.25), Color.white.opacity(0.05)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        /// Simulated float height above the canvas — 15mm (Section 1A parallax).
        public static let floatHeightMillimeters: CGFloat = 15

        /// Internal fill tint sitting under the blur.
        public static let fillTint = Color.white.opacity(0.06)
    }

    // MARK: - Typography (Section 1B)

    public enum Typography {
        /// Headers: SF Pro Display, 24pt Bold, tracking-wide (+0.5).
        public static func header() -> Font { .system(size: 24, weight: .bold, design: .default) }
        public static let headerTracking: CGFloat = 0.5

        /// Tasks: 16pt Regular, tracking-tight (-0.2).
        public static func task() -> Font { .system(size: 16, weight: .regular, design: .default) }
        public static let taskTracking: CGFloat = -0.2

        /// Metadata: 11pt Medium, all-caps.
        public static func metadata() -> Font { .system(size: 11, weight: .medium, design: .default) }
        public static let metadataTracking: CGFloat = 0.8

        /// Paywall header "Aether Absolute." — 22pt semibold tracking-wide.
        public static func paywallHeader() -> Font { .system(size: 22, weight: .semibold, design: .default) }
    }

    // MARK: - Physics constants (Section 2)

    public enum Physics {
        /// Pull-to-create non-linear spring stiffness, f(x) = x / (1 + kx).
        public static let pullDamping_k: Double = 0.005

        /// Pull threshold to materialize a new capsule (px).
        public static let pullThreshold: CGFloat = 120

        /// Right-swipe completion threshold as fraction of screen width.
        public static let completionThreshold: CGFloat = 0.40

        /// Left-swipe short reveal (snooze) and deep delete fractions.
        public static let snoozeRevealThreshold: CGFloat = 0.25
        public static let deleteThreshold: CGFloat = 0.60

        /// Pinch-to-insert gap that instantiates a subtask (px).
        public static let pinchInsertGap: CGFloat = 80

        /// Completion compression target damping ratio ζ = 0.85.
        public static let completionDampingRatio: Double = 0.85
    }

    // MARK: - Haptics timing (Section 2A / 2C)

    public enum Haptics {
        /// Medium impact pulse at the pull threshold (~15ms).
        public static let pullPulseDuration: Double = 0.015
    }
}

// MARK: - Spring helpers

public extension Animation {
    /// Critically-tuned spring matching the completion damping ratio ζ = 0.85
    /// from the equation  m·ẍ + c·ẋ + k·x = 0 (Section 2B).
    /// SwiftUI's `.interpolatingSpring` accepts a damping fraction directly.
    static func aetherCompletionCollapse() -> Animation {
        .interpolatingSpring(
            mass: 1.0,
            stiffness: 170,
            damping: 2.0 * Aether.Physics.completionDampingRatio * sqrt(170.0 * 1.0)
        )
    }

    /// Permission card scale-up: 300ms ease-out-back (Section 3, Step 5).
    static func aetherEaseOutBack(duration: Double = 0.3) -> Animation {
        .timingCurve(0.34, 1.56, 0.64, 1.0, duration: duration)
    }
}
