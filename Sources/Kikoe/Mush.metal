// The colourmush shader, ported from GLSL to a SwiftUI stitchable function.
//
// Domain-warped simplex noise bends the plane, five drifting anchors pull
// the five colours around it, and the blend happens in OKLab so mixes stay clean.
// Colours arrive as 15 floats: five OKLab triples, most dominant first.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// GLSL's mod floors; Metal's fmod truncates, which differs for negative x.
template <typename T> T glslMod(T x, float y) { return x - y * floor(x / y); }

// 2D simplex noise, Ashima Arts / Ian McEwan (MIT).
float3 permute(float3 x) { return glslMod(((x * 34.0) + 1.0) * x, 289.0); }

float snoise(float2 v) {
    const float4 C = float4(0.211324865405187, 0.366025403784439, -0.577350269189626, 0.024390243902439);
    float2 i = floor(v + dot(v, C.yy));
    float2 x0 = v - i + dot(i, C.xx);
    float2 i1 = (x0.x > x0.y) ? float2(1.0, 0.0) : float2(0.0, 1.0);
    float4 x12 = x0.xyxy + C.xxzz;
    x12.xy -= i1;
    i = glslMod(i, 289.0);
    float3 p = permute(permute(i.y + float3(0.0, i1.y, 1.0)) + i.x + float3(0.0, i1.x, 1.0));
    float3 m = max(0.5 - float3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), 0.0);
    m = m * m;
    m = m * m;
    float3 x = 2.0 * fract(p * C.www) - 1.0;
    float3 h = abs(x) - 0.5;
    float3 ox = floor(x + 0.5);
    float3 a0 = x - ox;
    m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);
    float3 g;
    g.x = a0.x * x0.x + h.x * x0.y;
    g.yz = a0.yz * x12.xz + h.yz * x12.yw;
    return 130.0 * dot(m, g);
}

float hash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float3 oklabToSrgb(float3 c) {
    float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
    float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
    float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
    l = l * l * l; m = m * m * m; s = s * s * s;
    float3 lin = float3(
         4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s);
    lin = clamp(lin, 0.0, 1.0);
    return mix(lin * 12.92, 1.055 * pow(lin, float3(1.0 / 2.4)) - 0.055, step(0.0031308, lin));
}

[[ stitchable ]] half4 mush(
    float2 position, half4 color,
    float2 size, float time, float intensity, float grain,
    device const float *lab, int labCount)
{
    float aspect = size.x / size.y;
    // SwiftUI's y grows downwards and GL's upwards; flip so the motion matches colourmush.
    float2 uv = float2(position.x, size.y - position.y) / size;
    float2 p = (uv - 0.5) * float2(aspect, 1.0);
    float t = time;

    // Two layers of warp, the second fed by the first, for the liquid look.
    float2 q = float2(snoise(p * 1.2 + float2(0.0, t * 0.15)),
                      snoise(p * 1.2 + float2(5.2, -t * 0.12)));
    float2 r = float2(snoise(p * 1.6 + 2.0 * q + float2(1.7, 9.2) + t * 0.10),
                      snoise(p * 1.6 + 2.0 * q + float2(8.3, 2.8) - t * 0.08));
    float2 w = p + intensity * (0.30 * q + 0.22 * r);

    float3 acc = float3(0.0);
    float total = 0.0;
    int n = min(labCount / 3, 5);
    for (int i = 0; i < n; i++) {
        float f = float(i);
        float2 anchor = float2(
            aspect * 0.42 * sin(t * 0.13 * (1.0 + f * 0.31) + f * 2.1),
            0.40 * cos(t * 0.17 * (1.0 + f * 0.23) + f * 1.3));
        float2 d = w - anchor;
        float weight = 1.0 / (dot(d, d) + 0.06);
        weight *= weight * (1.35 - 0.12 * f); // the dominant colour gets a bit more room
        acc += float3(lab[i * 3], lab[i * 3 + 1], lab[i * 3 + 2]) * weight;
        total += weight;
    }

    float3 c = total > 0.0 ? acc / total : float3(0.5, 0.0, 0.0);
    c.yz *= 1.12; // slightly richer than the source art
    float3 rgb = oklabToSrgb(c);

    // Grain doubles as dithering, which hides banding in the slow gradients.
    rgb += (hash(position + fract(t)) - 0.5) * grain;
    return half4(half3(clamp(rgb, 0.0, 1.0)), 1.0);
}
