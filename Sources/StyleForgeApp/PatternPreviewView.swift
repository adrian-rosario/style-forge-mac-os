import CoreGraphics
import SwiftUI

/// Repeats the returned tile across the view so the seam (or lack of one) is
/// immediately visible — the whole point of a seamless pattern.
@MainActor
struct PatternPreviewView: View {
    let tile: CGImage

    var body: some View {
        Image(decorative: tile, scale: 1.0)
            .resizable(resizingMode: .tile)
            .interpolation(.none)
    }
}
