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
    private(set) var smallImage: CGImage?  // pre-upscale, for crisp native-resolution tiling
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
    var gammaCorrect = false

    // Color cycle (M6) — a model timer advances the offset, so the user can pause
    // on a frame, scrub to an exact look, and capture it. Display-only (no re-render).
    var colorCycleEnabled = false
    var cycleRunning = false
    var cycleOffset = 0
    var cycleSpeed = 6.0
    private var cycleTask: Task<Void, Never>?

    // Pattern maker (M7) — calls the pattern-forge service; display-only, no re-render.
    var serviceURLString = "http://localhost:8080"
    var patternMode = "OFFSET"
    var patternBlend = 0.25
    var patternGroup = ""  // "" = none; else p1/p2/pm/pmm/p4/p4m (needs the pro engine)
    var selectedRegion: CGRect?  // in output-image pixel coordinates
    private(set) var patternTile: CGImage?
    private(set) var patternTileVersion = 0
    private(set) var activeEngineName: String?
    private(set) var isMakingPattern = false
    private(set) var patternError: String?

    // Repeat workspace (M8).
    var repeatType: RepeatType = .straight
    var repeatGhost = 0.35
    var repeatGuides = true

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
            smallImage = ImageBridge.cgImage(from: rendered.small)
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
        // error-diffusion is sequential, so it stays on the CPU. Gamma-correct
        // dithering is CPU-only (the GPU kernel works in sRGB), so it routes there.
        let dithered: PixelBuffer
        switch settings.ditherMode {
        case .none,
            .ordered where !settings.gammaCorrect:
            dithered =
                MetalPixelArtRenderer.shared?.render(
                    small, palette: palette, ordered: settings.ditherMode == .ordered,
                    strength: settings.ditherStrength)
                ?? Ditherer.apply(
                    small, palette: palette, mode: settings.ditherMode,
                    strength: settings.ditherStrength, gammaCorrect: settings.gammaCorrect)
        default:
            dithered = Ditherer.apply(
                small, palette: palette, mode: settings.ditherMode,
                strength: settings.ditherStrength, gammaCorrect: settings.gammaCorrect)
        }
        let output = NearestNeighborScaler.upscale(dithered, factor: settings.pixelScale)
        let indexed = PaletteCycle.index(dithered, palette: palette)
        return (output, small, palette, indexed)
    }

    // MARK: - Color cycle control

    func setCycle(enabled: Bool) {
        colorCycleEnabled = enabled
        if enabled { playCycle() } else { stopCycle() }
    }

    /// Start (or resume) advancing the palette offset at the chosen speed.
    func playCycle() {
        cycleRunning = true
        cycleTask?.cancel()
        cycleTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let interval = max(0.02, 1.0 / max(1.0, self.cycleSpeed))
                try? await Task.sleep(for: .seconds(interval))
                if Task.isCancelled { return }
                self.cycleOffset &+= 1
            }
        }
    }

    /// Freeze on the current frame (keeps the offset so the user can scrub/export).
    func pauseCycle() {
        cycleRunning = false
        cycleTask?.cancel()
        cycleTask = nil
    }

    func stopCycle() { pauseCycle() }

    /// Export the currently displayed cycled frame as a full-size PNG.
    func exportCycleFrame() {
        guard let source = cycleSource else { return }
        let frame = NearestNeighborScaler.upscale(
            PaletteCycle.recolor(source, offset: cycleOffset), factor: pixelScale)
        guard let cg = ImageBridge.cgImage(from: frame) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "pixel-art-cycle.png"
        if panel.runModal() == .OK, let url = panel.url { ImageBridge.writePNG(cg, to: url) }
    }

    /// Export the full color cycle as a looping animated GIF (one frame per palette
    /// color, at the chosen speed).
    func exportCycleGIF() {
        guard let source = cycleSource else { return }
        let frameCount = source.palette.colors.count
        guard frameCount >= 2 else { return }

        var frames: [CGImage] = []
        frames.reserveCapacity(frameCount)
        for offset in 0..<frameCount {
            let full = NearestNeighborScaler.upscale(
                PaletteCycle.recolor(source, offset: offset), factor: pixelScale)
            if let cg = ImageBridge.cgImage(from: full) { frames.append(cg) }
        }
        guard frames.count >= 2 else { return }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.gif]
        panel.nameFieldStringValue = "pixel-art-cycle.gif"
        if panel.runModal() == .OK, let url = panel.url {
            ImageBridge.writeAnimatedGIF(
                frames: frames, frameDelay: 1.0 / max(1.0, cycleSpeed), to: url)
        }
    }

    /// Send the current result + selected region to the pattern-forge service and
    /// show the returned seamless tile. Pixelation is local; tiling is the service.
    func generatePattern() {
        guard let region = selectedRegion, let small = smallImage else { return }
        // Tile the pre-upscale image for crisp, native-resolution tiles — map the
        // on-screen (upscaled) selection back into small-image pixels.
        let scale = max(1, pixelScale)
        let sx = min(max(0, Int(region.origin.x) / scale), small.width - 1)
        let sy = min(max(0, Int(region.origin.y) / scale), small.height - 1)
        let sw = min(max(1, Int(region.size.width) / scale), small.width - sx)
        let sh = min(max(1, Int(region.size.height) / scale), small.height - sy)
        guard let url = URL(string: serviceURLString), let png = ImageBridge.pngData(from: small)
        else {
            patternError = "Invalid service URL or image"
            return
        }
        let client = PatternForgeClient(baseURL: url)
        let options = PatternForgeClient.Options(
            mode: patternMode, blend: patternBlend, group: patternGroup.isEmpty ? nil : patternGroup)

        isMakingPattern = true
        patternError = nil
        Task {
            do {
                let data = try await client.makeTile(
                    imagePNG: png, x: sx, y: sy, width: sw, height: sh, options: options)
                patternTile = ImageBridge.cgImage(fromPNG: data)
                patternTileVersion &+= 1
                if patternTile == nil { patternError = "Could not decode the tile" }
                activeEngineName = try? await client.activeEngine()
            } catch let error as PatternForgeClient.ClientError {
                patternError = Self.describe(error)
            } catch {
                patternError = error.localizedDescription
            }
            isMakingPattern = false
        }
    }

    /// Export a solid (un-ghosted) swatch of the current tile in the chosen repeat.
    func exportRepeatSwatch() {
        guard let tile = patternTile,
            let swatch = RepeatComposer.render(
                tile: tile, type: repeatType, canvasW: 1024, canvasH: 1024,
                ghostOpacity: 1.0, highlightCenter: false)
        else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "repeat-swatch.png"
        if panel.runModal() == .OK, let url = panel.url { ImageBridge.writePNG(swatch, to: url) }
    }

    private static func describe(_ error: PatternForgeClient.ClientError) -> String {
        switch error {
        case .badURL: "Invalid service URL"
        case .httpStatus(let code): "Service returned HTTP \(code)"
        case .emptyResponse: "Service returned no data"
        }
    }

    private var currentSettings: PixelArtSettings {
        let mode: PaletteMode =
            switch paletteOption {
            case .extract: .extract(colorCount: extractColors)
            case .fixed(let id, _): .fixed(FixedPalettes.palette(id: id) ?? FixedPalettes.gameBoy)
            }
        return PixelArtSettings(
            pixelScale: pixelScale, paletteMode: mode, ditherMode: ditherMode,
            ditherStrength: ditherStrength, gammaCorrect: gammaCorrect)
    }
}
