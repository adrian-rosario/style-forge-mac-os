import StyleForgeKit
import SwiftUI

/// Palette cycling (M6). Recolors the small index map by the given palette offset
/// and scales it up crisply. The offset is owned by the model's timer, so the view
/// just renders whatever frame the model is on — which makes pause, scrub, and
/// capture trivial. Recoloring is a per-pixel table lookup, so it's cheap.
@MainActor
struct CyclingImageView: View {
    let source: IndexedImage
    let offset: Int

    var body: some View {
        if let cg = ImageBridge.cgImage(from: PaletteCycle.recolor(source, offset: offset)) {
            Image(decorative: cg, scale: 1.0)
                .resizable()
                .interpolation(.none)
                .aspectRatio(contentMode: .fit)
        } else {
            Color.clear
        }
    }
}
