//
//  PullToCreate.swift
//  Aether
//
//  Pull-to-Create mechanics (Section 2A). Models the elastic string-tension
//  stretch of the uppermost glass card via the non-linear spring equation:
//
//          f(x) = x / (1 + k·x),  k = 0.005
//
//  When the resisted pull breaches 120px, a new capsule materializes (boundary
//  pop) and a 15ms medium haptic fires exactly once. On release the inline text
//  field auto-focuses and the keyboard deploys.
//

import SwiftUI

@Observable
@MainActor
public final class PullToCreateModel {
    /// Raw finger travel distance (px).
    public private(set) var rawPull: CGFloat = 0
    /// Resisted/eased stretch actually applied to the card (px).
    public private(set) var resistedStretch: CGFloat = 0
    /// True once threshold breached during this gesture (debounces haptic).
    public private(set) var thresholdBreached: Bool = false
    /// Emits when a new capsule should be created (release past threshold).
    public var onCreate: (() -> Void)?

    private let k = Aether.Physics.pullDamping_k
    private let threshold = Aether.Physics.pullThreshold

    public init() {}

    /// Non-linear resistance: f(x) = x / (1 + k·x).
    private func resist(_ x: CGFloat) -> CGFloat {
        x / (1 + CGFloat(k) * x)
    }

    public func updatePull(_ distance: CGFloat) {
        guard distance > 0 else {
            rawPull = 0
            resistedStretch = 0
            return
        }
        rawPull = distance
        resistedStretch = resist(distance)

        if distance >= threshold && !thresholdBreached {
            thresholdBreached = true
            HapticEngine.shared.pullThresholdPulse()   // crisp 15ms medium pulse
        } else if distance < threshold {
            thresholdBreached = false
        }
    }

    public func release() {
        let didBreach = rawPull >= threshold
        // Spring the card back to rest.
        withAnimation(.aetherCompletionCollapse()) {
            rawPull = 0
            resistedStretch = 0
        }
        if didBreach {
            onCreate?()   // boundary-pop a fresh capsule + focus inline field
        }
        thresholdBreached = false
    }

    /// Normalized progress [0,1] toward the create threshold (for visuals).
    public var progress: CGFloat {
        min(rawPull / threshold, 1)
    }
}

/// A DragGesture wrapper that feeds a PullToCreateModel only when the list is
/// scrolled to the top boundary.
public struct PullToCreateGesture: ViewModifier {
    @Bindable var model: PullToCreateModel
    var isAtTop: Bool

    public func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    guard isAtTop, value.translation.height > 0 else { return }
                    model.updatePull(value.translation.height)
                }
                .onEnded { _ in
                    model.release()
                }
        )
    }
}

public extension View {
    func pullToCreate(_ model: PullToCreateModel, isAtTop: Bool) -> some View {
        modifier(PullToCreateGesture(model: model, isAtTop: isAtTop))
    }
}
