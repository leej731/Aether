//
//  Color+Aether.swift
//  Aether
//
//  Hex initialization, channel decomposition, and perceptual blending used by
//  the cognitive-load palette interpolation and emotional-profile tinting.
//

import SwiftUI

public extension Color {

    /// Initialize from a hex string: "#RRGGBB" or "#RRGGBBAA".
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)

        let r, g, b, a: Double
        switch s.count {
        case 6:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1.0
        case 8:
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        default:
            r = 0; g = 0; b = 0; a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// Decompose into RGBA components (uses UIKit bridge).
    var rgbaComponents: (r: Double, g: Double, b: Double, a: Double) {
        #if canImport(UIKit)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b), Double(a))
        #else
        return (0, 0, 0, 1)
        #endif
    }

    /// Linear interpolation toward another color by `fraction` in [0,1].
    func blended(to other: Color, fraction: Double) -> Color {
        let f = min(max(fraction, 0), 1)
        let a = rgbaComponents
        let b = other.rgbaComponents
        return Color(
            .sRGB,
            red:   a.r + (b.r - a.r) * f,
            green: a.g + (b.g - a.g) * f,
            blue:  a.b + (b.b - a.b) * f,
            opacity: a.a + (b.a - a.a) * f
        )
    }

    /// SIMD vector form for handing colors to Metal uniforms.
    var simd4: SIMD4<Float> {
        let c = rgbaComponents
        return SIMD4<Float>(Float(c.r), Float(c.g), Float(c.b), Float(c.a))
    }
}
