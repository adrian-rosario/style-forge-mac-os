import Foundation

/// A quantized image stored as palette *indices* rather than colors — the form
/// that makes palette-rotation (color cycling) cheap.
public struct IndexedImage: Sendable, Equatable {
    public let width: Int
    public let height: Int
    public let indices: [Int]
    public let palette: Palette

    public init(width: Int, height: Int, indices: [Int], palette: Palette) {
        self.width = width
        self.height = height
        self.indices = indices
        self.palette = palette
    }
}

/// Classic palette cycling: keep each pixel's index fixed, rotate the palette's
/// colors by an offset, and the image appears to flow.
public enum PaletteCycle {
    /// Map an already-quantized image to palette indices.
    public static func index(_ image: PixelBuffer, palette: Palette) -> IndexedImage {
        var lookup: [RGBColor: Int] = [:]
        for (i, c) in palette.colors.enumerated() where lookup[c] == nil { lookup[c] = i }
        let indices = image.pixels.map { lookup[$0] ?? nearestIndex(of: $0, in: palette) }
        return IndexedImage(
            width: image.width, height: image.height, indices: indices, palette: palette)
    }

    /// Recolor with the palette rotated by `offset` positions.
    public static func recolor(_ indexed: IndexedImage, offset: Int) -> PixelBuffer {
        let colors = indexed.palette.colors
        let n = colors.count
        let pixels = indexed.indices.map { idx -> RGBColor in
            guard n > 0 else { return RGBColor(r: 0, g: 0, b: 0) }
            return colors[((idx + offset) % n + n) % n]
        }
        return PixelBuffer(width: indexed.width, height: indexed.height, pixels: pixels)
    }

    private static func nearestIndex(of color: RGBColor, in palette: Palette) -> Int {
        var best = 0
        var bestDistance = Int.max
        for (i, c) in palette.colors.enumerated() {
            let d = color.squaredDistance(to: c)
            if d < bestDistance {
                bestDistance = d
                best = i
            }
        }
        return best
    }
}
