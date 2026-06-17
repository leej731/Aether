//
//  GlassSurface.swift
//  Aether
//
//  The reusable "Liquid Glass" surface primitive (Section 1A). Composes, in
//  order, the four mandated layers:
//      1. 40px backdrop blur over the live mesh canvas
//      2. internal fill tint
//      3. 1.5% monochromatic film-grain noise (Metal `filmGrain`)
//      4. 1.0px micro-stroke border with white 0.25 -> 0.05 corner gradient
//      5. gyroscope-driven specular parallax highlight
//

import SwiftUI

public struct GlassSurface<S: Shape>: ViewModifier {
    public var shape: S
    public var tilt: SIMD2<Float>
    public var time: TimeInterval

    public init(shape: S, tilt: SIMD2<Float>, time: TimeInterval) {
        self.shape = shape
        self.tilt = tilt
        self.time = time
    }

    public func body(content: Content) -> some View {
        content
            .background {
                shape
                    // (1) 40px backdrop blur — the BackdropFilter equivalent.
                    .fill(.ultraThinMaterial)
                    .background(
                        shape.fill(Aether.Glass.fillTint)  // (2) fill tint
                    )
                    // (5) specular parallax highlight from gyroscope.
                    .layerEffect(
                        ShaderLibrary.specularParallax(
                            .float2(tilt.x, tilt.y)
                        ),
                        maxSampleOffset: .zero
                    )
                    .blur(radius: 0) // material already blurs; placeholder for tuning
            }
            // (3) film-grain overlay at 1.5% opacity.
            .overlay {
                shape
                    .fill(Color.white)
                    .colorEffect(
                        ShaderLibrary.filmGrain(
                            .float(time),
                            .float(Float(Aether.Glass.grainOpacity))
                        )
                    )
                    .opacity(Aether.Glass.grainOpacity)
                    .blendMode(.overlay)
                    .allowsHitTesting(false)
            }
            // (4) micro-stroke gradient border.
            .overlay {
                shape
                    .stroke(Aether.Glass.borderGradient,
                            lineWidth: Aether.Glass.borderWidth)
            }
            .clipShape(shape)
            // Floating-sheet drop shadow (15mm float metaphor).
            .shadow(color: .black.opacity(0.35),
                    radius: 24, x: 0, y: 12)
    }
}

public extension View {
    /// Apply the Liquid Glass surface treatment with a given shape.
    func liquidGlass<S: Shape>(_ shape: S,
                               tilt: SIMD2<Float> = .zero,
                               time: TimeInterval = 0) -> some View {
        modifier(GlassSurface(shape: shape, tilt: tilt, time: time))
    }

    /// Convenience for the standard rounded card shape.
    func liquidGlassCard(tilt: SIMD2<Float> = .zero,
                         time: TimeInterval = 0,
                         cornerRadius: CGFloat = Aether.Glass.cardCornerRadius) -> some View {
        liquidGlass(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                    tilt: tilt, time: time)
    }
}
