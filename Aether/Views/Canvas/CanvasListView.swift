//
//  CanvasListView.swift
//  Aether
//
//  The primary workspace: a category's task list floating on the Liquid Glass
//  canvas. Hosts pull-to-create, swipe actions, and pinch-to-insert, and
//  surfaces the paywall when a gated action is attempted.
//

import SwiftUI

public struct CanvasListView: View {
    @Bindable var store: AetherStore
    @State private var motion = MotionManager()
    @State private var pull = PullToCreateModel()
    @State private var pinch = PinchInsertModel()
    @State private var draftText = ""
    @State private var isCreating = false

    public init(store: AetherStore) { self.store = store }

    public var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                FluidMeshCanvas()

                VStack(spacing: 0) {
                    header

                    ScrollView {
                        // Boundary-pop capsule for a fresh task.
                        if isCreating {
                            InlineNLPField(text: $draftText) { result in
                                if let cat = store.selectedCategory {
                                    store.addTask(from: result, to: cat)
                                }
                                isCreating = false
                            }
                            .liquidGlass(Capsule(style: .continuous), tilt: motion.tilt, time: t)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        LazyVStack(spacing: 12) {
                            ForEach(Array((store.selectedCategory?.tasks ?? []).enumerated()), id: \.element.id) { index, task in
                                TaskCardView(
                                    task: task,
                                    tilt: motion.tilt,
                                    time: t,
                                    onComplete: { store.complete(task) },
                                    onSnooze: { store.snooze(task, by: 15 * 60) },
                                    onDelete: { store.delete(task) }
                                )
                                if pinch.insertionIndex == index {
                                    EtchedInsertBoundary(opacity: pinch.boundaryOpacity)
                                        .frame(height: pinch.gap)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, isCreating ? 0 : max(0, pull.resistedStretch))
                    }
                }
            }
            .pullToCreate(pull, isAtTop: true)
            .onAppear {
                motion.start()
                pull.onCreate = {
                    withAnimation(.aetherEaseOutBack()) { isCreating = true }
                }
                pinch.onInsert = { idx in
                    if let cat = store.selectedCategory {
                        store.insertSubtask(in: cat, at: idx)
                    }
                }
            }
            .onDisappear { motion.stop() }
            .overlay { paywallOverlay }
        }
    }

    private var header: some View {
        HStack {
            Text(store.selectedCategory?.title.uppercased() ?? "AETHER")
                .font(Aether.Typography.header())
                .tracking(Aether.Typography.headerTracking)
                .foregroundStyle(.white)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    @ViewBuilder
    private var paywallOverlay: some View {
        if let trigger = store.pendingPaywall {
            PaywallModal(
                trigger: trigger,
                onPurchase: { store.pendingPaywall = nil; store.reload() },
                onDismiss: { store.pendingPaywall = nil }
            )
            .transition(.opacity)
        }
    }
}
