// Glass-bubble refraction for the profile hero (HeroBubbles in ChannelInfoView.swift).
// Inside the bubble each pixel looks a little further out from the centre: a slight zoom in the middle and,
// towards the rim, the scene from just outside the bubble, like the glass bubbles of the new Telegram profile.
#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] float2 bubbleLens(float2 position, float4 bounds, float radius) {
    float2 c = bounds.xy + bounds.zw * 0.5;
    float2 v = (position - c) / radius;
    float r = length(v);
    if (r <= 0.0 || r >= 1.2) return position;
    float s = 0.85 * r + 0.6 * r * r * r * r;
    float d = min(s - r, 0.49);
    return position + v / r * d * radius;
}
