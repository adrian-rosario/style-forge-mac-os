#include <metal_stdlib>
using namespace metal;

// Per-pixel quantize + optional ordered (Bayer) dither. Each pixel is
// independent, so this parallelizes cleanly. Colors are worked in 0–255 to match
// the CPU reference. `spread` of 0 means no dithering (hard snap).
kernel void quantizeDither(
    texture2d<float, access::read> inTex [[texture(0)]],
    texture2d<float, access::write> outTex [[texture(1)]],
    constant float3 *palette [[buffer(0)]],
    constant uint &paletteCount [[buffer(1)]],
    constant float *bayer [[buffer(2)]],
    constant uint &bayerOrder [[buffer(3)]],
    constant float &spread [[buffer(4)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= outTex.get_width() || gid.y >= outTex.get_height()) { return; }
    if (paletteCount == 0) { outTex.write(inTex.read(gid), gid); return; }

    float3 c = inTex.read(gid).rgb * 255.0;

    if (spread > 0.0 && bayerOrder > 0) {
        uint bi = (gid.y % bayerOrder) * bayerOrder + (gid.x % bayerOrder);
        c += (bayer[bi] - 0.5) * spread;
    }
    c = clamp(c, 0.0, 255.0);

    float bestDist = 1e20;
    float3 best = c;
    for (uint i = 0; i < paletteCount; i++) {
        float3 d = c - palette[i];
        float dist = dot(d, d);
        if (dist < bestDist) {
            bestDist = dist;
            best = palette[i];
        }
    }
    outTex.write(float4(best / 255.0, 1.0), gid);
}
