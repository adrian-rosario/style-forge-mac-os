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

    @State private var rendered: CGImage?

    private struct RenderKey: Equatable {
        let type: RepeatType
        let ghost: Double
        let guides: Bool
        let version: Int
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
        .task(id: RenderKey(type: type, ghost: ghostOpacity, guides: showGuides, version: version)) {
            rendered = RepeatComposer.render(
                tile: tile, type: type, canvasW: 720, canvasH: 720,
                ghostOpacity: CGFloat(ghostOpacity), highlightCenter: showGuides)
        }
    }
}
