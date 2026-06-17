//
//  SwipeActions.swift
//  Aether
//
//  Swipe-to-Action sequences (Section 2B). Horizontal swipes follow an
//  asymmetric path with an active color wash beneath the glass.
//
//    Right-swipe (Completion): 1:1 finger tracking. Past 40% width a green
//      (#34C759) wash flows behind the glass; on release the card collapses
//      to 0px height with damping ratio ζ = 0.85.
//
//    Left-swipe: short (<25% width) reveals the Time-Snooze radial selector;
//      deep (>60% width) triggers the shatter-delete particle sequence.
//

import SwiftUI

public enum SwipeOutcome: Equatable {
    case none
    case complete
    case snooze
    case delete
}

@Observable
@MainActor
public final class SwipeModel {
    public var offset: CGFloat = 0
    public private(set) var outcome: SwipeOutcome = .none
    public var screenWidth: CGFloat = 390

    public var onComplete: (() -> Void)?
    public var onSnooze: (() -> Void)?
    public var onDelete: (() -> Void)?

    public init() {}

    private var completionPoint: CGFloat { screenWidth * Aether.Physics.completionThreshold }
    private var snoozePoint: CGFloat { screenWidth * Aether.Physics.snoozeRevealThreshold }
    private var deletePoint: CGFloat { screenWidth * Aether.Physics.deleteThreshold }

    public func drag(_ translation: CGFloat) {
        offset = translation   // 1:1 tracking
        if translation > completionPoint {
            outcome = .complete
        } else if translation < -deletePoint {
            outcome = .delete
        } else if translation < -snoozePoint {
            outcome = .snooze
        } else {
            outcome = .none
        }
    }

    /// Green completion wash intensity [0,1] for the under-glass layer.
    public var completionWash: CGFloat {
        guard offset > 0 else { return 0 }
        return min(offset / completionPoint, 1)
    }

    public func release() {
        switch outcome {
        case .complete:
            HapticEngine.shared.completionSuccess()
            // Collapse handled by the card view (height -> 0 with ζ=0.85).
            onComplete?()
        case .delete:
            HapticEngine.shared.shatterDelete()
            onDelete?()
        case .snooze:
            onSnooze?()
            withAnimation(.aetherCompletionCollapse()) { offset = -snoozePoint }
        case .none:
            withAnimation(.aetherCompletionCollapse()) { offset = 0 }
        }
    }
}
