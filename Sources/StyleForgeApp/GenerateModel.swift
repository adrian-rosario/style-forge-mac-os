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
        var id: String { rawValue }
        var displayName: String { self == .interlace ? "Interlace (weave)" : "Knot" }
    }

    var kind: Kind = .interlace
    var serviceURLString = "http://localhost:8080"
    var size = 256
    var period = 48
    var core = 24
    var casing = 5
    var pad = 40
    var breaks = ""

    private(set) var image: CGImage?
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
        guard let image else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "\(kind.rawValue).png"
        if panel.runModal() == .OK, let url = panel.url { ImageBridge.writePNG(image, to: url) }
    }

    private func buildOptions() -> [String: String] {
        var options: [String: String] = [
            "type": kind.rawValue,
            "period": String(period),
            "core": String(core),
            "casing": String(casing),
        ]
        if kind == .knot {
            options["pad"] = String(pad)
            if !breaks.isEmpty { options["breaks"] = breaks }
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
