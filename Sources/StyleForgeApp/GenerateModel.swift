import AppKit
import CoreGraphics
import Foundation
import Observation
import StyleForgeKit

/// Drives the Generate pane: a parametric pattern (weave/knot) rendered live by the
/// pattern-forge service. No source image or region — just parameters. Changes are
/// debounced, so dragging a slider streams updates without piling up requests.
@MainActor
@Observable
final class GenerateModel {

    enum Kind: String, CaseIterable, Identifiable {
        case interlace
        case knot
        case geo
        case fret
        case frieze
        case rosette
        case field
        case knotfield
        case knotwork
        var id: String { rawValue }
        var displayName: String {
            switch self {
            case .interlace: "Interlace (weave)"
            case .knot: "Knot"
            case .geo: "Geometric"
            case .fret: "Fret (meander)"
            case .frieze: "Frieze (border)"
            case .rosette: "Rosette (medallion)"
            case .field: "Charted field"
            case .knotfield: "Knotwork (woven field)"
            case .knotwork: "Knotwork panels"
            }
        }
    }

    static let geoStyles = ["chevron", "diamond", "basket"]
    static let friezeGroups = ["p1", "p1m1", "p11m", "p2", "p2mm"]
    static let fieldMotifs = ["diamond", "cross", "star", "step"]

    var kind: Kind = .interlace
    var serviceURLString = "http://localhost:8080"
    var size = 256
    var period = 48
    var core = 24
    var casing = 5
    var pad = 40
    var breaks = ""
    var geoStyle = "chevron"
    var thickness = 10
    var folds = 8
    var rosetteMirror = true
    var friezeGroup = "p2mm"
    var fieldMotif = "diamond"
    var cell = 12
    var knotOutline = false

    // Knotwork woven field (type=knotfield, Pro): breaks every `block` periods; seamless.
    var block = 2
    var knotfieldWall = "checker"
    var knotfieldWeave = "diagonal"  // diagonal plait knots, or "ortho" (straight woven bars → plate 18)
    var group = 1  // ortho only: bars per band (2 = plate-18 doubled bars)
    var knotfieldOutline = false
    var knotfieldPreset = KnotFieldPresets.defaultID

    /// Apply a curated preset (TILE-A): set the knotfield params from the named bundle.
    func applyKnotFieldPreset(_ id: String) {
        guard let p = KnotFieldPresets.find(id) else { return }
        knotfieldPreset = id
        period = p.period
        block = p.block
        core = p.core
        casing = p.casing
        knotfieldWall = p.wall
        knotfieldWeave = p.weave
        group = p.group
        knotfieldOutline = p.outline
    }

    // Knotwork-panel mode: a real drawn panel sliced from a reference plate, recolored live.
    var knotworkPlateID = KnotworkLibrary.defaultPlateID
    var knotworkPanelID = "01"

    // Shared across every generator: the selected pair is sent as fg/bg hex to the service (knotwork
    // panels included, now that their tiles are served by the Pro `type=motif` engine). The choice
    // is either a fixed curated palette or one the local model drafted (OS-1) — both supply the same
    // fg/bg hex and colors through `PaletteProviding`, so the generators don't care which it is.
    enum PaletteChoice: Hashable {
        case curated(CuratedPalette)
        case generated(String)  // GeneratedPalette.id
    }

    var paletteChoice: PaletteChoice = .curated(.inkOnCream)

    /// The palette currently driving every generator, whatever its source. Falls back to the
    /// default curated pair if a generated id is somehow stale (e.g. the list was replaced).
    var activePalette: any PaletteProviding {
        switch paletteChoice {
        case .curated(let curated):
            return curated
        case .generated(let id):
            return generatedPalettes.first { $0.id == id } ?? CuratedPalette.inkOnCream
        }
    }

    // MARK: - Palettes from a theme (OS-1)

    /// Validated drafts from the local model, offered beside the curated palettes.
    private(set) var generatedPalettes: [GeneratedPalette] = []
    /// The "From a theme" field text (explicit action — inference is seconds, not a live slider).
    var themeInput = ""
    private(set) var isGeneratingPalettes = false
    private(set) var paletteError: String?

    /// Injectable so the app uses the real local Ollama and tests swap a fake in — the model never
    /// reaches the network itself.
    private let paletteSource: any ThemePaletteSource

    init(paletteSource: any ThemePaletteSource = OllamaClient()) {
        self.paletteSource = paletteSource
    }

    /// Ask the local model for palettes on `themeInput`, validate, and append the survivors. The
    /// model only drafts: `PaletteResponseParser` (inside the source) has already dropped anything
    /// invalid before we see it. Unreachable server or an empty result shows a friendly message.
    func generatePalettes() {
        let theme = themeInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !theme.isEmpty, !isGeneratingPalettes else { return }
        isGeneratingPalettes = true
        paletteError = nil
        let source = paletteSource
        Task {
            do {
                let drafts = try await source.palettes(theme: theme)
                if drafts.isEmpty {
                    paletteError = "No usable palettes came back. Try a different theme."
                } else {
                    mergeGenerated(drafts)
                }
            } catch {
                paletteError = Self.friendlyMessage(for: error)
            }
            isGeneratingPalettes = false
        }
    }

    /// Append drafts not already present (dedup by the color-pair id) and select the first new one.
    private func mergeGenerated(_ drafts: [GeneratedPalette]) {
        let existing = Set(generatedPalettes.map(\.id))
        let fresh = drafts.filter { !existing.contains($0.id) }
        generatedPalettes.append(contentsOf: fresh)
        if let first = fresh.first ?? drafts.first {
            paletteChoice = .generated(first.id)
            scheduleRender()
        }
    }

    private static func friendlyMessage(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .cannotConnectToHost, .cannotFindHost, .networkConnectionLost,
                .notConnectedToInternet, .timedOut:
                return "Couldn't reach Ollama at localhost:11434. Is it running?"
            default:
                break
            }
        }
        return "Palette generation failed: \(error.localizedDescription)"
    }

    // Repeat/compose the generated unit (COMP-A bridge).
    var repeatEnabled = false
    var repeatType: RepeatType = .straight
    var canvas = 512  // the size the tiled pattern fits to

    // Frame the pattern (COMP-B): the field inside a frieze border with corner motifs. The
    // canvas size is shared with Repeat; the selected palette colors field, border and corners.
    var frameEnabled = false
    var frameBorder = 56  // thickness of the border ring
    var frameInset = 24  // paper margin outside the ring
    var frameGroup = "p1m1"  // frieze group for the border strip
    var framePeriod = 48  // desired frieze period; snapped so whole repeats span each edge

    /// Seamless generators interweave when regenerated at a bigger size; bounded ones
    /// (bordered knot, radial medallion) must be stamped into a lattice instead.
    var isContinuous: Bool {
        switch kind {
        case .knot, .rosette, .knotwork: false
        default: true
        }
    }

    private(set) var image: CGImage?
    private(set) var imageVersion = 0
    private(set) var isRendering = false
    private(set) var errorMessage: String?

    private var renderTask: Task<Void, Never>?

    func scheduleRender() {
        renderTask?.cancel()
        // Framed: fetch field + border strip + corner, composite locally (COMP-B).
        if frameEnabled {
            scheduleFramedRender()
            return
        }
        guard let url = URL(string: serviceURLString) else {
            errorMessage = "Invalid service URL"
            return
        }
        let client = PatternForgeClient(baseURL: url)
        // Seamless types regenerate at the full canvas when tiled (an interwoven all-over);
        // bounded types stay at the unit size and get stamped into a lattice.
        let renderSize = (repeatEnabled && isContinuous) ? canvas : size
        let w = renderSize, h = renderSize
        let options = buildOptions()
        isRendering = true
        errorMessage = nil
        renderTask = Task {
            try? await Task.sleep(for: .milliseconds(150))  // debounce slider drags
            if Task.isCancelled { return }
            do {
                let data = try await client.generate(width: w, height: h, options: options)
                if Task.isCancelled { return }
                image = ImageBridge.cgImage(fromPNG: data)
                imageVersion &+= 1
                if image == nil { errorMessage = "Could not decode the pattern" }
            } catch let error as PatternForgeClient.ClientError {
                errorMessage = describe(error)
            } catch {
                errorMessage = error.localizedDescription
            }
            isRendering = false
        }
    }

    /// COMP-B: render the current pattern as a framed panel. Three pieces — the field at the
    /// interior size, one frieze strip sized to an edge, and a corner medallion — are fetched
    /// with the selected palette and composited by `FrameComposer`. If any piece fails, nothing
    /// is composed: the previous image stays and the error shows.
    private func scheduleFramedRender() {
        guard let url = URL(string: serviceURLString) else {
            errorMessage = "Invalid service URL"
            return
        }
        let client = PatternForgeClient(baseURL: url)
        let side = canvas
        let layout = FrameLayout(canvasW: side, canvasH: side, border: frameBorder, inset: frameInset)
        let rule = 2
        let band = layout.border - 2 * FrameLayout.bandPadding(border: layout.border, rule: rule)
        let fieldSide = layout.fieldRect(gutter: FrameLayout.defaultGutter(border: layout.border)).width

        // Field: continuous types regenerate at the field's size (one interwoven all-over);
        // bounded units stay at `size` and are laid n×n as whole units; a frieze band is stacked.
        let fieldOptions = buildOptions()
        let fieldRequest: Int
        var cols = 1
        var rows = 1
        switch kind {
        case .knot, .rosette, .knotwork:
            fieldRequest = size
            cols = FrameLayout.fittedPeriod(edgeLength: fieldSide, desired: size).count
            rows = cols
        case .frieze:
            fieldRequest = fieldSide
            rows = FrameLayout.fittedPeriod(edgeLength: fieldSide, desired: period).count
        default:
            fieldRequest = fieldSide
        }

        // Border strip: snap the period so whole repeats span the edge, then ask for exactly
        // that many (the frieze engine returns width = whole periods, height = `height`).
        let active = activePalette
        let fit = FrameLayout.fittedPeriod(edgeLength: layout.top.width, desired: framePeriod)
        let stripOptions: [String: String] = [
            "type": "frieze", "group": frameGroup, "period": String(fit.period),
            "height": String(band), "fg": active.fgHex, "bg": active.bgHex,
        ]
        // Corner: an 8-fold medallion (the rosette engine's floor is 64 px; scaled to the band).
        let cornerSide = max(64, band)
        let cornerOptions: [String: String] = [
            "type": "rosette", "folds": "8", "mirror": "true",
            "fg": active.fgHex, "bg": active.bgHex,
        ]
        let fg = active.fg
        let bg = active.bg
        let border = frameBorder
        let inset = frameInset
        let fieldCols = cols
        let fieldRows = rows

        isRendering = true
        errorMessage = nil
        renderTask = Task {
            try? await Task.sleep(for: .milliseconds(150))  // debounce slider drags
            if Task.isCancelled { return }
            do {
                async let stripData = client.generate(
                    width: fit.count * fit.period, height: band, options: stripOptions)
                async let cornerData = client.generate(
                    width: cornerSide, height: cornerSide, options: cornerOptions)
                let fieldData = try await client.generate(
                    width: fieldRequest, height: fieldRequest, options: fieldOptions)
                let field = ImageBridge.cgImage(fromPNG: fieldData)
                let stripPNG = try await stripData
                let cornerPNG = try await cornerData
                if Task.isCancelled { return }
                let strip = ImageBridge.cgImage(fromPNG: stripPNG)
                let corner = ImageBridge.cgImage(fromPNG: cornerPNG)
                if let field, let strip, let corner,
                    let framed = FrameComposer.render(
                        field: field, strip: strip, corner: corner,
                        canvasW: side, canvasH: side, border: border, inset: inset,
                        fg: fg, bg: bg, rule: rule, fieldCols: fieldCols, fieldRows: fieldRows)
                {
                    image = framed
                    imageVersion &+= 1
                } else {
                    errorMessage = "Could not compose the frame"
                }
            } catch {
                // Superseded by a newer render: it owns isRendering/errorMessage now.
                if Task.isCancelled { return }
                if let clientError = error as? PatternForgeClient.ClientError {
                    errorMessage = describe(clientError)
                } else {
                    errorMessage = error.localizedDescription
                }
            }
            isRendering = false
        }
    }

    func exportImage() {
        let output: CGImage?
        // Continuous + tiled: `image` is already the canvas-size interwoven field — export it.
        // Bounded + tiled: stamp the unit into the repeat lattice.
        // Framed: `image` is already the composed panel — export it as-is.
        if repeatEnabled && !isContinuous && !frameEnabled, let img = image {
            output = RepeatComposer.render(
                tile: img, type: repeatType, canvasW: canvas, canvasH: canvas,
                ghostOpacity: 1.0, highlightCenter: false)
        } else {
            output = image
        }
        guard let output else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        let suffix = frameEnabled ? "-framed" : (repeatEnabled ? "-repeat" : "")
        panel.nameFieldStringValue = "\(kind.rawValue)\(suffix).png"
        if panel.runModal() == .OK, let url = panel.url { ImageBridge.writePNG(output, to: url) }
    }

    private func buildOptions() -> [String: String] {
        var options: [String: String] = ["type": kind.rawValue, "period": String(period)]
        // The selected palette (curated or model-generated) applies to every service generator via
        // the fg/bg color hook.
        let active = activePalette
        options["fg"] = active.fgHex
        options["bg"] = active.bgHex
        switch kind {
        case .interlace:
            options["core"] = String(core)
            options["casing"] = String(casing)
        case .knot:
            options["core"] = String(core)
            options["casing"] = String(casing)
            options["pad"] = String(pad)
            if !breaks.isEmpty { options["breaks"] = breaks }
            if knotOutline { options["style"] = "outline" }
        case .geo:
            options["style"] = geoStyle
            options["thickness"] = String(thickness)
        case .fret:
            options["thickness"] = String(thickness)
        case .frieze:
            options["group"] = friezeGroup
        case .rosette:
            options["folds"] = String(folds)
            options["mirror"] = rosetteMirror ? "true" : "false"
        case .field:
            options["motif"] = fieldMotif
            options["cell"] = String(cell)
        case .knotfield:
            options["block"] = String(block)
            options["core"] = String(core)
            options["casing"] = String(casing)
            options["wall"] = knotfieldWall
            options["weave"] = knotfieldWeave
            options["group"] = String(group)
            if knotfieldOutline { options["style"] = "outline" }
        case .knotwork:
            // Served by the Pro `type=motif` engine (the curated tiles live in Pro, not the app).
            options["type"] = "motif"
            options["plate"] = knotworkPlateID
            options["panel"] = String(Int(knotworkPanelID) ?? 1)
        }
        return options
    }

    private func describe(_ error: PatternForgeClient.ClientError) -> String {
        switch error {
        case .badURL: "Invalid service URL"
        case .httpStatus(let code): "Service returned HTTP \(code)"
        case .emptyResponse: "Service returned no data"
        }
    }
}
