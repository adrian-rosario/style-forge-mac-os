import Foundation

/// The full set of knobs that turn a source image into pixel art. A plain value
/// type so the same settings always produce the same output (deterministic), and
/// so the UI can bind to it directly.
public struct PixelArtSettings: Sendable, Equatable {
    /// Downscale factor before quantizing — higher means chunkier pixels.
    public var pixelScale: Int

    /// Where the target palette comes from.
    public var paletteMode: PaletteMode

    /// Error-distribution method when snapping to the palette.
    public var ditherMode: DitherMode

    /// Dither intensity, 0 (off) ... 1 (full).
    public var ditherStrength: Double

    /// Dither in linear light rather than sRGB bytes (more color-accurate).
    public var gammaCorrect: Bool

    public init(
        pixelScale: Int = 6,
        paletteMode: PaletteMode = .extract(colorCount: 16),
        ditherMode: DitherMode = .floydSteinberg,
        ditherStrength: Double = 1.0,
        gammaCorrect: Bool = false
    ) {
        self.pixelScale = max(1, pixelScale)
        self.paletteMode = paletteMode
        self.ditherMode = ditherMode
        self.ditherStrength = min(max(ditherStrength, 0), 1)
        self.gammaCorrect = gammaCorrect
    }

    public static let `default` = PixelArtSettings()
}
