//
//  TaskCardView.swift
//  Aether
//
//  A single floating Liquid Glass task card with the full Section 2B swipe
//  action surface: green completion wash, snooze reveal, deep-swipe shatter
//  delete, and the ζ=0.85 collapse-to-0px completion animation.
//

import SwiftUI

public struct TaskCardView: View {
    public var task: TaskItem
    public var tilt: SIMD2<Float>
    public var time: TimeInterval

    @State private var swipe = SwipeModel()
    @State private var isCollapsing = false
    @State private var isShattering = false
    @State private var cardHeight: CGFloat = 72

    public var onComplete: () -> Void
    public var onSnooze: () -> Void
    public var onDelete: () -> Void

    public init(task: TaskItem,
                tilt: SIMD2<Float> = .zero,
                time: TimeInterval = 0,
                onComplete: @escaping () -> Void,
                onSnooze: @escaping () -> Void,
                onDelete: @escaping () -> Void) {
        self.task = task
        self.tilt = tilt
        self.time = time
        self.onComplete = onComplete
        self.onSnooze = onSnooze
        self.onDelete = onDelete
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack {
                // (under-glass) completion color wash — green #34C759.
                RoundedRectangle(cornerRadius: Aether.Glass.cardCornerRadius, style: .continuous)
                    .fill(Aether.Palette.emerald.opacity(Double(swipe.completionWash) * 0.9))

                // (under-glass) delete/snooze targets revealed on left swipe.
                HStack {
                    Spacer()
                    Text(swipe.outcome == .delete ? "DELETE" : "SNOOZE")
                        .font(Aether.Typography.metadata())
                        .tracking(Aether.Typography.metadataTracking)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.trailing, 28)
                        .opacity(swipe.offset < 0 ? 1 : 0)
                }

                // The glass card itself.
                cardBody
                    .liquidGlassCard(tilt: tilt, time: time)
                    .offset(x: swipe.offset)
                    .opacity(isShattering ? 0 : 1)

                // Shatter particles overlay for deep-delete.
                if isShattering {
                    ShatterEffect(isActive: isShattering, bounds: geo.size) {
                        onDelete()
                    }
                }
            }
            .onAppear { swipe.screenWidth = geo.size.width }
        }
        .frame(height: isCollapsing ? 0 : cardHeight)
        .clipped()
        .gesture(
            DragGesture(minimumDistance: 12)
                .onChanged { swipe.drag($0.translation.width) }
                .onEnded { _ in handleRelease() }
        )
    }

    private var cardBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(task.title)
                .font(Aether.Typography.task())
                .tracking(Aether.Typography.taskTracking)
                .foregroundStyle(.white.opacity(0.92))
                .strikethrough(task.isCompleted, color: .white.opacity(0.5))

            metadataRow
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    @ViewBuilder
    private var metadataRow: some View {
        HStack(spacing: 10) {
            if let due = task.dueDate {
                metaTag(due.formatted(date: .abbreviated, time: .shortened))
            }
            if let loc = task.triggerLocation {
                metaTag("@ \(loc.label.uppercased())")
            }
            if task.intervalLoop != nil {
                metaTag("REPEATS")
            }
            if task.priority.isCritical {
                metaTag("CRITICAL").foregroundStyle(Aether.Palette.crimson)
            }
        }
    }

    private func metaTag(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Aether.Typography.metadata())
            .tracking(Aether.Typography.metadataTracking)
            .foregroundStyle(.white.opacity(0.55))
    }

    private func handleRelease() {
        swipe.onComplete = {
            // Collapse vertically to 0px with ζ = 0.85 spring.
            withAnimation(.aetherCompletionCollapse()) {
                isCollapsing = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { onComplete() }
        }
        swipe.onSnooze = onSnooze
        swipe.onDelete = {
            isShattering = true   // ShatterEffect calls onDelete when done.
        }
        swipe.release()
    }
}
