import Foundation

/// The CPU reference pipeline: turns a source image into palette-locked, dithered
/// pixel art. Deterministic — the same buffer and settings always produce the same
/// output. The GPU path (M3) mirrors this.
public enum PixelArtPipeline {
    public static func render(_ image: PixelBuffer, settings: PixelArtSettings) -> PixelBuffer {
        let small = Downscaler.downscale(image, factor: settings.pixelScale)
        let palette = resolvePalette(settings.paletteMode, from: small)
        let dithered = Ditherer.apply(
            small, palette: palette, mode: settings.ditherMode, strength: settings.ditherStrength,
            gammaCorrect: settings.gammaCorrect)
        return NearestNeighborScaler.upscale(dithered, factor: settings.pixelScale)
    }

    /// The concrete palette for a run: a built-in one, or one extracted from the
    /// (already downscaled) image.
    static func resolvePalette(_ mode: PaletteMode, from image: PixelBuffer) -> Palette {
        switch mode {
        case .fixed(let palette): palette
        case .extract(let colorCount): PaletteExtractor.medianCut(image.pixels, colorCount: colorCount)
        }
    }
}
