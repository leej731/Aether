//
//  PaywallModal.swift
//  Aether
//
//  Self-contained monetization overlay (Section 5). Triggered on the 4th list
//  category attempt or when toggling a Location Trigger on the free tier.
//
//    • Ultra-blurred dark glass modal slides up to occupy the lower 75%.
//    • Header "Aether Absolute." in 22pt semibold tracking-wide.
//    • Free vs Absolute comparison grid.
//    • Single wide frosted CTA with cycling iridescent sheen (Metal shader),
//      reading "Double-Click to Unlock".
//    • Double-click launches inline Apple Pay; success resolves into a
//      full-screen liquid-ripple clearing animation.
//

import SwiftUI

public enum PaywallTrigger {
    case fourthCategory
    case locationToggle
}

public struct PaywallModal: View {
    public var trigger: PaywallTrigger
    public var onPurchase: () -> Void
    public var onDismiss: () -> Void

    @State private var lastTap: Date?
    @State private var purchasing = false
    @State private var cleared = false

    public init(trigger: PaywallTrigger,
                onPurchase: @escaping () -> Void,
                onDismiss: @escaping () -> Void) {
        self.trigger = trigger
        self.onPurchase = onPurchase
        self.onDismiss = onDismiss
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Dimmed scrim that dismisses on tap.
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture { onDismiss() }

                modalContent(height: geo.size.height * 0.75)
                    .transition(.move(edge: .bottom))

                if cleared {
                    LiquidRippleClearing { onPurchase() }
                        .ignoresSafeArea()
                }
            }
        }
    }

    private func modalContent(height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Capsule().fill(.white.opacity(0.25))
                .frame(width: 40, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

            Text("Aether Absolute.")
                .font(Aether.Typography.paywallHeader())
                .tracking(0.5)
                .foregroundStyle(.white)

            comparisonGrid

            Spacer()

            ctaButton
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
                .overlay(
                    RoundedRectangle(cornerRadius: 36, style: .continuous)
                        .fill(Color.black.opacity(0.45))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 36, style: .continuous)
                        .stroke(Aether.Glass.borderGradient, lineWidth: 1)
                )
        }
    }

    private var comparisonGrid: some View {
        HStack(alignment: .top, spacing: 16) {
            tierColumn(
                title: "Core (Free)",
                rows: ["3 Active List Categories",
                       "Standard Time Notification Triggers",
                       "Basic Fluid Interface Schemes"],
                accent: .white.opacity(0.6)
            )
            tierColumn(
                title: "Absolute (Premium)",
                rows: ["Infinite Fluid Workspace Canvases",
                       "Spatial Location & Proximity Geofencing",
                       "High-Frequency Persistent Alert Loops"],
                accent: Aether.Palette.cerulean
            )
        }
    }

    private func tierColumn(title: String, rows: [String], accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(Aether.Typography.metadata())
                .tracking(Aether.Typography.metadataTracking)
                .foregroundStyle(accent)
            ForEach(rows, id: \.self) { row in
                Text(row)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var ctaButton: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        // Cycling metallic iridescent sheen (Metal shader).
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(.white.opacity(0.001))
                            .layerEffect(ShaderLibrary.iridescentSheen(.float2(320, 56),
                                                                       .float(t)),
                                         maxSampleOffset: .zero)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Aether.Glass.borderGradient, lineWidth: 1)
                    )

                if purchasing {
                    ProgressView().tint(.white)
                } else {
                    Text("Double-Click to Unlock")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .frame(height: 56)
            .contentShape(Rectangle())
            .onTapGesture { registerTap() }
        }
    }

    private func registerTap() {
        let now = Date.now
        if let last = lastTap, now.timeIntervalSince(last) < 0.35 {
            lastTap = nil
            beginPurchase()
        } else {
            lastTap = now
        }
    }

    private func beginPurchase() {
        purchasing = true
        // Inline Apple Pay over the glass surface (StoreKit handled by service).
        PurchaseService.shared.purchaseAbsolute { success in
            purchasing = false
            if success {
                withAnimation(.easeIn(duration: 0.3)) { cleared = true }
            }
        }
    }
}

/// Full-screen liquid-ripple clearing animation on successful purchase.
public struct LiquidRippleClearing: View {
    public var onFinished: () -> Void
    @State private var scale: CGFloat = 0

    public init(onFinished: @escaping () -> Void) { self.onFinished = onFinished }

    public var body: some View {
        Circle()
            .fill(Aether.Palette.cerulean.opacity(0.5))
            .scaleEffect(scale)
            .blendMode(.plusLighter)
            .onAppear {
                withAnimation(.easeOut(duration: 0.7)) { scale = 6 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { onFinished() }
            }
    }
}
