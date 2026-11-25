import Foundation

/// Quantizes an image to a palette, optionally dithering to preserve gradients
/// across a small palette. Every output pixel is a palette color.
public enum Ditherer {
    public static func apply(
        _ image: PixelBuffer, palette: Palette, mode: DitherMode, strength: Double
    ) -> PixelBuffer {
        guard !palette.colors.isEmpty, image.width > 0, image.height > 0 else { return image }
        switch mode {
        case .none: return snap(image, palette)
        case .ordered: return ordered(image, palette, strength: strength)
        case .floydSteinberg: return diffuse(image, palette, .floydSteinberg, strength: strength)
        case .atkinson: return diffuse(image, palette, .atkinson, strength: strength)
        }
    }

    // MARK: - Modes

    private static func snap(_ image: PixelBuffer, _ palette: Palette) -> PixelBuffer {
        var out = image.pixels
        for i in out.indices { out[i] = palette.nearest(to: out[i]) }
        return PixelBuffer(width: image.width, height: image.height, pixels: out)
    }

    /// Ordered (Bayer) dither: nudge each pixel by a threshold offset, then snap.
    private static func ordered(
        _ image: PixelBuffer, _ palette: Palette, strength: Double
    ) -> PixelBuffer {
        let order = 4
        let thresholds = BayerMatrix.thresholds(order: order)
        let spread = 48.0 * strength
        var out = image.pixels
        for y in 0..<image.height {
            for x in 0..<image.width {
                let offset = (thresholds[y % order][x % order] - 0.5) * spread
                let c = image[x, y]
                let nudged = RGBColor(
                    r: clampByte(Double(c.r) + offset),
                    g: clampByte(Double(c.g) + offset),
                    b: clampByte(Double(c.b) + offset))
                out[y * image.width + x] = palette.nearest(to: nudged)
            }
        }
        return PixelBuffer(width: image.width, height: image.height, pixels: out)
    }

    /// Error-diffusion dither in a float working buffer, scaled by `strength`.
    private static func diffuse(
        _ image: PixelBuffer, _ palette: Palette, _ kernel: ErrorDiffusionKernel, strength: Double
    ) -> PixelBuffer {
        let w = image.width, h = image.height
        var rf = image.pixels.map { Double($0.r) }
        var gf = image.pixels.map { Double($0.g) }
        var bf = image.pixels.map { Double($0.b) }
        var out = image.pixels

        for y in 0..<h {
            for x in 0..<w {
                let idx = y * w + x
                let current = RGBColor(
                    r: clampByte(rf[idx]), g: clampByte(gf[idx]), b: clampByte(bf[idx]))
                let chosen = palette.nearest(to: current)
                out[idx] = chosen

                let er = (rf[idx] - Double(chosen.r)) * strength
                let eg = (gf[idx] - Double(chosen.g)) * strength
                let eb = (bf[idx] - Double(chosen.b)) * strength
                for n in kernel.weights {
                    let nx = x + n.dx, ny = y + n.dy
                    guard nx >= 0, nx < w, ny >= 0, ny < h else { continue }
                    let nIdx = ny * w + nx
                    rf[nIdx] += er * n.weight
                    gf[nIdx] += eg * n.weight
                    bf[nIdx] += eb * n.weight
                }
            }
        }
        return PixelBuffer(width: w, height: h, pixels: out)
    }

    private static func clampByte(_ v: Double) -> UInt8 {
        UInt8(min(255, max(0, v.rounded())))
    }
}
