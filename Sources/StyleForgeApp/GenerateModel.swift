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

    // Repeat/compose the generated unit (COMP-A bridge).
    var repeatEnabled = false
    var repeatType: RepeatType = .straight
    var canvas = 512  // the size the tiled pattern fits to

    private(set) var image: CGImage?
    private(set) var imageVersion = 0
    private(set) var isRendering = false
    private(set) var errorMessage: String?

    private var renderTask: Task<Void, Never>?

    func scheduleRender() {
        renderTask?.cancel()
        guard let url = URL(string: serviceURLString) else {
            errorMessage = "Invalid service URL"
            return
        }
        let client = PatternForgeClient(baseURL: url)
        let w = size, h = size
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

    func exportImage() {
        let output: CGImage?
        if repeatEnabled, let img = image {
            output = RepeatComposer.render(
                tile: img, type: repeatType, canvasW: canvas, canvasH: canvas,
                ghostOpacity: 1.0, highlightCenter: false)
        } else {
            output = image
        }
        guard let output else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "\(kind.rawValue)\(repeatEnabled ? "-repeat" : "").png"
        if panel.runModal() == .OK, let url = panel.url { ImageBridge.writePNG(output, to: url) }
    }

    private func buildOptions() -> [String: String] {
        var options: [String: String] = ["type": kind.rawValue, "period": String(period)]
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
