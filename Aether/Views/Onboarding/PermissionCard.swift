//
//  PermissionCard.swift
//  Aether
//
//  Step 5 of onboarding (Section 3). A floating glass permission card scales up
//  300ms ease-out-back from center, presenting two pill selectors. Tapping
//  either triggers a liquid ripple expanding from the touch point to the card
//  bounds before invoking the native OS permission prompt.
//

import SwiftUI

public struct PermissionCard: View {
    public var time: TimeInterval

    @State private var appeared = false
    @State private var ripple: (origin: CGPoint, active: Bool) = (.zero, false)

    public init(time: TimeInterval) { self.time = time }

    public var body: some View {
        VStack(spacing: 22) {
            Text("Two quick permissions")
                .font(Aether.Typography.header())
                .tracking(Aether.Typography.headerTracking)
                .foregroundStyle(.white)

            pill("Grant System Notifications") {
                PermissionService.shared.requestNotifications()
            }
            pill("Enable Geofencing Alerts") {
                PermissionService.shared.requestLocationAlways()
            }
        }
        .padding(28)
        .frame(maxWidth: 340)
        .liquidGlassCard(time: time)
        .overlay { rippleOverlay }
        .scaleEffect(appeared ? 1 : 0.6)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.aetherEaseOutBack(duration: 0.3)) { appeared = true }
        }
    }

    private func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background {
                Capsule().fill(.ultraThinMaterial)
                Capsule().stroke(Aether.Glass.borderGradient, lineWidth: 1)
            }
            .contentShape(Capsule())
            .onTapGesture {
                HapticEngine.shared.ripple()
                withAnimation(.easeOut(duration: 0.45)) { ripple.active = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    ripple.active = false
                    action()
                }
            }
    }

    @ViewBuilder
    private var rippleOverlay: some View {
        if ripple.active {
            Circle()
                .fill(.white.opacity(0.18))
                .scaleEffect(ripple.active ? 4 : 0)
                .blendMode(.plusLighter)
                .allowsHitTesting(false)
        }
    }
}
