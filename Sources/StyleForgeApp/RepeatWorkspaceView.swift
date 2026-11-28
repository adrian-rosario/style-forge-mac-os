import CoreGraphics
import StyleForgeKit
import SwiftUI

/// The repeat-design workspace: shows the tile laid out in the chosen repeat with
/// the center cell solid and neighbors ghosted, so the overlap zones are visible
/// while designing. Re-renders when the tile or repeat options change.
@MainActor
struct RepeatWorkspaceView: View {
    let tile: CGImage
    let type: RepeatType
    let ghostOpacity: Double
    let showGuides: Bool
    let version: Int
    var canvasSize: Int = 720

    @State private var rendered: CGImage?

    private struct RenderKey: Equatable {
        let type: RepeatType
        let ghost: Double
        let guides: Bool
        let version: Int
        let canvas: Int
    }

    var body: some View {
        ZStack {
            if let rendered {
                Image(decorative: rendered, scale: 1.0)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
            } else {
                ProgressView()
            }
        }
        .task(
            id: RenderKey(
                type: type, ghost: ghostOpacity, guides: showGuides, version: version,
                canvas: canvasSize)
        ) {
            rendered = RepeatComposer.render(
                tile: tile, type: type, canvasW: canvasSize, canvasH: canvasSize,
                ghostOpacity: CGFloat(ghostOpacity), highlightCenter: showGuides)
        }
    }
}
