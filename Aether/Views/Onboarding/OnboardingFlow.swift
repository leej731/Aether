//
//  OnboardingFlow.swift
//  Aether
//
//  Frictionless Sensory Exploration onboarding (Section 3). Not a passive
//  carousel — an interactive initialization script that teaches the physics:
//
//    Step 1  Active Surface Synthesis    — empty canvas + "Pull the canvas
//                                           downward to begin."
//    Step 2  Interactive Sandbox Target  — user must perform Pull-to-Create.
//    Step 3  Contextual Intake           — inline input for primary life focus.
//    Step 4  System Calibration          — typed word morphs into the first
//                                           category; mesh retints to its
//                                           emotional profile.
//    Step 5  Permission Access           — floating glass card (300ms
//                                           ease-out-back) with two pill
//                                           selectors + liquid ripple.
//

import SwiftUI

public enum OnboardingStep: Int {
    case synthesis, sandbox, intake, calibration, permissions, finished
}

@Observable
@MainActor
public final class OnboardingModel {
    public var step: OnboardingStep = .synthesis
    public var focusText: String = ""
    public var emotionalTint: Color = Aether.Palette.cerulean
    public var createdCategoryTitle: String?

    public var onComplete: ((String, String) -> Void)?   // (title, tintHex)

    public init() {}

    public func didPullToCreate() {
        guard step == .sandbox || step == .synthesis else { return }
        withAnimation(.easeInOut(duration: 0.5)) { step = .intake }
    }

    public func commitFocus() {
        let trimmed = focusText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let tint = EmotionalProfiler.tint(for: trimmed)
        let tintHex = EmotionalProfiler.tintHex(for: trimmed)
        createdCategoryTitle = trimmed
        // Step 4: fluid text-morph + mesh retint.
        withAnimation(.easeInOut(duration: Aether.Physics.pullDamping_k == 0 ? 1 : 1.2)) {
            emotionalTint = tint
            step = .calibration
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            withAnimation(.aetherEaseOutBack()) { self.step = .permissions }
            self.onComplete?(trimmed, tintHex)
        }
    }
}

public struct OnboardingFlow: View {
    @Bindable var model: OnboardingModel
    @State private var pull = PullToCreateModel()

    public init(model: OnboardingModel) { self.model = model }

    public var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                FluidMeshCanvas(emotionalOverride: model.emotionalTint)

                switch model.step {
                case .synthesis, .sandbox:
                    synthesisPrompt
                case .intake, .calibration:
                    intakeCapsule(time: t)
                case .permissions:
                    PermissionCard(time: t)
                case .finished:
                    EmptyView()
                }
            }
            .pullToCreate(pull, isAtTop: true)
            .onAppear {
                pull.onCreate = { model.didPullToCreate() }
                if model.step == .synthesis {
                    withAnimation(.easeInOut(duration: 0.8).delay(0.4)) {
                        model.step = .sandbox
                    }
                }
            }
        }
    }

    // Step 1/2
    private var synthesisPrompt: some View {
        VStack {
            Spacer()
            Text("Pull the canvas downward to begin.")
                .font(Aether.Typography.header())
                .tracking(Aether.Typography.headerTracking)
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .offset(y: pull.resistedStretch)   // visually reacts to pull
                .opacity(model.step == .sandbox ? 1 : 0)
            Spacer()
            Spacer()
        }
        .padding()
    }

    // Step 3/4
    private func intakeCapsule(time: TimeInterval) -> some View {
        VStack {
            InlineNLPField(
                text: $model.focusText,
                placeholder: "Name your primary life focus (e.g., Work, Health, Design)."
            ) { _ in
                model.commitFocus()
            }
            .liquidGlass(Capsule(style: .continuous), time: time)
            .padding(.horizontal, 20)
            .padding(.top, 80)

            Spacer()
        }
    }
}
