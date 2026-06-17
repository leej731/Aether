//
//  PinchToInsert.swift
//  Aether
//
//  Pinch-to-Insert Spatial Mapping (Section 2C). Two fingers on separate tasks
//  spread apart to open negative space between them; a dashed glass-etched
//  boundary expands, and when the gap reaches 80px a new subtask card is
//  instantiated exactly between the parent items with dual-point haptics.
//

import SwiftUI

@Observable
@MainActor
public final class PinchInsertModel {
    /// Current expanded gap between the two pinched rows (px).
    public private(set) var gap: CGFloat = 0
    /// Index in the list where the new subtask will be inserted.
    public var insertionIndex: Int?
    /// Fired once the gap threshold is reached.
    public var onInsert: ((Int) -> Void)?

    private var didFire = false
    private let threshold = Aether.Physics.pinchInsertGap   // 80px

    public init() {}

    public func update(separation: CGFloat, between index: Int) {
        gap = max(0, separation)
        insertionIndex = index
        if gap >= threshold && !didFire {
            didFire = true
            HapticEngine.shared.dualPointInsert()
            onInsert?(index)
        }
    }

    public func reset() {
        withAnimation(.aetherCompletionCollapse()) { gap = 0 }
        didFire = false
        insertionIndex = nil
    }

    /// Opacity of the dashed etched boundary, ramping in with the gap.
    public var boundaryOpacity: Double {
        Double(min(gap / threshold, 1)) * 0.6
    }
}

/// Dashed glass-etched divider drawn in the expanding negative space.
public struct EtchedInsertBoundary: View {
    public var opacity: Double
    public init(opacity: Double) { self.opacity = opacity }

    public var body: some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .stroke(style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
            .foregroundStyle(.white.opacity(opacity))
            .frame(height: 2)
            .padding(.horizontal, 24)
    }
}
