import StyleForgeKit
import SwiftUI

/// Animated palette cycling (M6). Each frame rotates the locked palette by an
/// offset derived from the clock, recolors the small index map, and scales it up
/// crisply. Recoloring is a per-pixel table lookup, so it's cheap enough to run
/// on every animation tick.
@MainActor
struct CyclingImageView: View {
    let source: IndexedImage
    let speed: Double

    var body: some View {
        TimelineView(.animation) { timeline in
            let offset = Int(timeline.date.timeIntervalSinceReferenceDate * speed)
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
}
