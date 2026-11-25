import Foundation

/// Box-average downscale: each output pixel is the mean of the `factor`×`factor`
/// block it covers. Averaging before quantizing keeps the pixel art clean instead
/// of noisy. Output size is `ceil(width / factor)` × `ceil(height / factor)`.
public enum Downscaler {
    public static func downscale(_ image: PixelBuffer, factor: Int) -> PixelBuffer {
        let f = max(1, factor)
        guard f > 1, image.width > 0, image.height > 0 else { return image }

        let outW = (image.width + f - 1) / f
        let outH = (image.height + f - 1) / f
        var out = [RGBColor](repeating: RGBColor(r: 0, g: 0, b: 0), count: outW * outH)

        for oy in 0..<outH {
            for ox in 0..<outW {
                var rSum = 0, gSum = 0, bSum = 0, count = 0
                for by in 0..<f {
                    let sy = oy * f + by
                    if sy >= image.height { break }
                    for bx in 0..<f {
                        let sx = ox * f + bx
                        if sx >= image.width { break }
                        let c = image[sx, sy]
                        rSum += Int(c.r)
                        gSum += Int(c.g)
                        bSum += Int(c.b)
                        count += 1
                    }
                }
                out[oy * outW + ox] = RGBColor(
                    r: UInt8(rSum / count), g: UInt8(gSum / count), b: UInt8(bSum / count))
            }
        }
        return PixelBuffer(width: outW, height: outH, pixels: out)
    }
}
