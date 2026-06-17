//
//  AetherShaders.metal
//  Aether
//
//  Metal shader library backing the Liquid Glass canvas (Section 1A) and the
//  paywall CTA sheen (Section 5). These are authored as SwiftUI `Shader`
//  functions (stitchable) so they can be applied with `.colorEffect`,
//  `.distortionEffect`, and `.layerEffect` modifiers on iOS 17+.
//
//  Functions
//  ---------
//    fluidMesh        – three organic noise-morphed blobs whose palette and
//                       morph frequency are driven by the cognitive-load state.
//    filmGrain        – 1.5% monochromatic digital grain overlay.
//    iridescentSheen  – cycling metallic sheen for the paywall CTA button.
//    specularParallax – gyroscope-driven highlight shift on glass borders.
//

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// ---------------------------------------------------------------------------
// Value noise (cheap, tileable-ish) used to morph the mesh blobs.
// ---------------------------------------------------------------------------
static float hash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float valueNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float a = hash21(i);
    float b = hash21(i + float2(1.0, 0.0));
    float c = hash21(i + float2(0.0, 1.0));
    float d = hash21(i + float2(1.0, 1.0));
    float2 u = f * f * (3.0 - 2.0 * f);   // smoothstep
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

static float fbm(float2 p) {
    float v = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 4; i++) {
        v += amp * valueNoise(p);
        p *= 2.0;
        amp *= 0.5;
    }
    return v;
}

// Distance-field "blob" centered at c, soft radius r, morphed by noise.
static float blob(float2 uv, float2 c, float r, float time, float freq, float seed) {
    float2 d = uv - c;
    float n = fbm(uv * 2.5 + float2(seed, seed) + time * freq);
    float wobble = r * (0.65 + 0.5 * n);
    float dist = length(d);
    return smoothstep(wobble, wobble * 0.35, dist);
}

// ---------------------------------------------------------------------------
// fluidMesh
//   position : pixel position (provided by SwiftUI)
//   color    : sampled source color (ignored; we synthesize)
//   size     : layer size in pixels
//   time     : seconds
//   energy   : cognitive load [0,1] (calm -> intense)
//   freq     : morph frequency in Hz (0.05 .. 0.15)
//   calmA/B  : calm palette primary/secondary (rgba)
//   hotA/B   : intense palette primary/secondary (rgba)
// ---------------------------------------------------------------------------
[[ stitchable ]]
half4 fluidMesh(float2 position,
                half4 color,
                float2 size,
                float time,
                float energy,
                float freq,
                half4 calmA, half4 calmB,
                half4 hotA,  half4 hotB) {
    float2 uv = position / size;

    // Three organic, non-symmetrical blob anchors (slowly drifting).
    float2 c0 = float2(0.28 + 0.05 * sin(time * freq * 6.2831),
                       0.30 + 0.04 * cos(time * freq * 5.1));
    float2 c1 = float2(0.74 + 0.04 * cos(time * freq * 4.3),
                       0.38 + 0.05 * sin(time * freq * 7.0));
    float2 c2 = float2(0.50 + 0.06 * sin(time * freq * 3.7 + 1.5),
                       0.78 + 0.04 * cos(time * freq * 6.1 + 0.7));

    float b0 = blob(uv, c0, 0.42, time, freq, 1.0);
    float b1 = blob(uv, c1, 0.36, time, freq, 9.0);
    float b2 = blob(uv, c2, 0.40, time, freq, 17.0);

    // Palette lerp by cognitive energy.
    half4 primary   = mix(calmA, hotA, half(energy));
    half4 secondary = mix(calmB, hotB, half(energy));

    half4 col = half4(0.0);
    col = mix(col, primary,   half(b0));
    col = mix(col, secondary, half(b1 * 0.9));
    col = mix(col, primary,   half(b2 * 0.7));

    // Deep canvas base where no blob reaches.
    half4 base = half4(0.039, 0.039, 0.06, 1.0); // ~#0A0A0F
    float blend = clamp(b0 + b1 + b2, 0.0, 1.0);
    return mix(base, col, half(blend));
}

// ---------------------------------------------------------------------------
// filmGrain — 1.5% monochromatic digital grain (Section 1A).
// Applied as a .colorEffect over the blurred glass surface.
// ---------------------------------------------------------------------------
[[ stitchable ]]
half4 filmGrain(float2 position, half4 color, float time, float intensity) {
    float g = hash21(position + fract(time) * 100.0);
    float grain = (g - 0.5) * intensity;   // intensity ~= 0.015
    return half4(color.rgb + half3(grain), color.a);
}

// ---------------------------------------------------------------------------
// iridescentSheen — cycling metallic sheen for the paywall CTA (Section 5).
// A diagonal moving band with a thin-film interference hue shift.
// ---------------------------------------------------------------------------
[[ stitchable ]]
half4 iridescentSheen(float2 position, half4 color, float2 size, float time) {
    float2 uv = position / size;
    float band = sin((uv.x + uv.y) * 6.2831 - time * 1.4);
    band = pow(max(band, 0.0), 6.0);   // tight specular band

    // Thin-film hue cycling.
    float hue = fract(time * 0.15 + uv.x * 0.3);
    half3 iri = half3(
        0.5 + 0.5 * cos(6.2831 * (hue + 0.0)),
        0.5 + 0.5 * cos(6.2831 * (hue + 0.33)),
        0.5 + 0.5 * cos(6.2831 * (hue + 0.66))
    );

    half3 result = color.rgb + iri * half(band) * 0.6h;
    return half4(result, color.a);
}

// ---------------------------------------------------------------------------
// specularParallax — gyroscope-driven highlight shift on glass borders
// (Section 1A, simulating a 3D glass sheet floating 15mm above canvas).
//   tilt : normalized device tilt vector (x,y) in [-1,1]
// ---------------------------------------------------------------------------
[[ stitchable ]]
half4 specularParallax(float2 position, half4 color, float2 size, float2 tilt) {
    float2 uv = position / size;
    // Highlight center shifts opposite to tilt to mimic a floating sheet.
    float2 highlightCenter = float2(0.5, 0.35) - tilt * 0.25;
    float d = distance(uv, highlightCenter);
    float spec = smoothstep(0.5, 0.0, d) * 0.35;
    half3 result = color.rgb + half3(spec);
    return half4(result, color.a);
}
