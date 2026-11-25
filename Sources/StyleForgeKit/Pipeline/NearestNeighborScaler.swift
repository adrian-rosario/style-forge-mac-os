import Foundation

/// Nearest-neighbor upscale: replicate each pixel into a `factor`×`factor` block,
/// so the quantized pixels stay crisp and blocky instead of blurring.
public enum NearestNeighborScaler {
    public static func upscale(_ image: PixelBuffer, factor: Int) -> PixelBuffer {
        let f = max(1, factor)
        guard f > 1, image.width > 0, image.height > 0 else { return image }

        let outW = image.width * f
        let outH = image.height * f
        var out = [RGBColor](repeating: RGBColor(r: 0, g: 0, b: 0), count: outW * outH)

        for oy in 0..<outH {
            let sy = oy / f
            for ox in 0..<outW {
                out[oy * outW + ox] = image[ox / f, sy]
            }
        }
        return PixelBuffer(width: outW, height: outH, pixels: out)
    }
}
