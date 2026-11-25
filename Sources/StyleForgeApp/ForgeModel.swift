import AppKit
import CoreGraphics
import Foundation
import Observation
import StyleForgeKit
import UniformTypeIdentifiers

/// Owns the loaded image, the inspector settings, and the rendered result. UI
/// lives on the main actor; the (CPU) render runs on a detached task and swaps
/// the output in when done. The expensive downscale is cached so palette/dither
/// tweaks stay fast; a short debounce keeps slider-drags from piling up. Truly
/// real-time preview is the GPU path (M3).
@MainActor
@Observable
final class ForgeModel {
    private(set) var source: PixelBuffer?
    private(set) var sourceImage: CGImage?
    private(set) var outputImage: CGImage?
    private(set) var resolvedPalette: Palette?
    private(set) var isRendering = false

    /// Index map of the latest result, for color cycling (M6). Rebuilt each render.
    private(set) var cycleSource: IndexedImage?

    // Inspector settings (plain — the view triggers a render on change).
    var pixelScale = 6
    var paletteOption: PaletteOption = .extract
    var extractColors = 16
    var ditherMode: DitherMode = .floydSteinberg
    var ditherStrength = 1.0

    // Color cycle (M6) — display-only, so these do NOT trigger a re-render.
    var colorCycleEnabled = false
    var cycleSpeed = 6.0

    private var renderTask: Task<Void, Never>?
    private var cachedSmall: PixelBuffer?
    private var cachedScale = -1

    var hasImage: Bool { source != nil }

    func openWithPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { openImage(at: url) }
    }

    func exportWithPanel() {
        guard let outputImage else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "pixel-art.png"
        if panel.runModal() == .OK, let url = panel.url { ImageBridge.writePNG(outputImage, to: url) }
    }

    func exportPaletteWithPanel() {
        guard let resolvedPalette else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "palette.gpl"
        if panel.runModal() == .OK, let url = panel.url {
            try? PaletteExport.gpl(resolvedPalette).write(to: url, atomically: true, encoding: .utf8)
        }
    }

    func openImage(at url: URL) {
        guard let cg = ImageBridge.loadCGImage(from: url),
            let buffer = ImageBridge.pixelBuffer(from: cg)
        else { return }
        sourceImage = cg
        source = buffer
        cachedSmall = nil
        cachedScale = -1
        scheduleRender()
    }

    func scheduleRender() {
        guard let source else { return }
        renderTask?.cancel()

        let settings = currentSettings
        let cached = (cachedScale == settings.pixelScale) ? cachedSmall : nil
        isRendering = true

        renderTask = Task {
            try? await Task.sleep(for: .milliseconds(120))  // debounce rapid changes
            if Task.isCancelled { return }

            let rendered = await Task.detached(priority: .userInitiated) {
                Self.run(source: source, settings: settings, cachedSmall: cached)
            }.value
            if Task.isCancelled { return }

            cachedSmall = rendered.small
            cachedScale = settings.pixelScale
            resolvedPalette = rendered.palette
            cycleSource = rendered.indexed
            outputImage = ImageBridge.cgImage(from: rendered.output)
            isRendering = false
        }
    }

    /// The pipeline steps, mirroring `PixelArtPipeline` but reusing a cached
    /// downscale when the pixel size hasn't changed. Pure/off-main.
    nonisolated private static func run(
        source: PixelBuffer, settings: PixelArtSettings, cachedSmall: PixelBuffer?
    ) -> (output: PixelBuffer, small: PixelBuffer, palette: Palette, indexed: IndexedImage) {
        let small = cachedSmall ?? Downscaler.downscale(source, factor: settings.pixelScale)
        let palette: Palette =
            switch settings.paletteMode {
            case .fixed(let p): p
            case .extract(let n): PaletteExtractor.medianCut(small.pixels, colorCount: n)
            }
        // GPU for the parallelizable modes (none/ordered), with a CPU fallback;
        // error-diffusion is sequential, so it stays on the CPU.
        let dithered: PixelBuffer
        switch settings.ditherMode {
        case .none, .ordered:
            dithered =
                MetalPixelArtRenderer.shared?.render(
                    small, palette: palette, ordered: settings.ditherMode == .ordered,
                    strength: settings.ditherStrength)
                ?? Ditherer.apply(
                    small, palette: palette, mode: settings.ditherMode,
                    strength: settings.ditherStrength)
        case .floydSteinberg, .atkinson:
            dithered = Ditherer.apply(
                small, palette: palette, mode: settings.ditherMode,
                strength: settings.ditherStrength)
        }
        let output = NearestNeighborScaler.upscale(dithered, factor: settings.pixelScale)
        let indexed = PaletteCycle.index(dithered, palette: palette)
        return (output, small, palette, indexed)
    }

    private var currentSettings: PixelArtSettings {
        let mode: PaletteMode =
            switch paletteOption {
            case .extract: .extract(colorCount: extractColors)
            case .fixed(let id, _): .fixed(FixedPalettes.palette(id: id) ?? FixedPalettes.gameBoy)
            }
        return PixelArtSettings(
            pixelScale: pixelScale, paletteMode: mode, ditherMode: ditherMode,
            ditherStrength: ditherStrength)
    }
}
