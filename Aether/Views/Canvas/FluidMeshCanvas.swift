//
//  FluidMeshCanvas.swift
//  Aether
//
//  The root adaptive canvas (Section 1A). Renders three organic, noise-morphed
//  mesh blobs via the `fluidMesh` Metal shader. Palette and morph frequency are
//  bound to the live CognitiveLoadEngine state and smoothly transition over 1.5s.
//

import SwiftUI

public struct FluidMeshCanvas: View {
    @Environment(CognitiveLoadEngine.self) private var load

    /// Optional override tint used during onboarding emotional calibration.
    public var emotionalOverride: Color?

    public init(emotionalOverride: Color? = nil) {
        self.emotionalOverride = emotionalOverride
    }

    public var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate

            let calmA = (emotionalOverride ?? load.calmPalette.primary).simd4
            let calmB = load.calmPalette.secondary.simd4
            let hotA  = load.intensePalette.primary.simd4
            let hotB  = load.intensePalette.secondary.simd4

            GeometryReader { geo in
                Rectangle()
                    .fill(Aether.Palette.canvasDark)
                    .colorEffect(
                        ShaderLibrary.fluidMesh(
                            .float2(geo.size.width, geo.size.height),
                            .float(t),
                            .float(Float(load.renderedEnergy)),
                            .float(Float(load.currentFrequency)),
                            .float4(calmA.x, calmA.y, calmA.z, calmA.w),
                            .float4(calmB.x, calmB.y, calmB.z, calmB.w),
                            .float4(hotA.x,  hotA.y,  hotA.z,  hotA.w),
                            .float4(hotB.x,  hotB.y,  hotB.z,  hotB.w)
                        )
                    )
            }
            .ignoresSafeArea()
        }
    }
}
