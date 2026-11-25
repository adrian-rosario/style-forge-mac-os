import CoreGraphics
import SwiftUI

/// Two images overlaid with a draggable divider: left of the divider shows the
/// original, right shows the result. Drag anywhere to move the split.
@MainActor
struct BeforeAfterCanvas: View {
    let original: CGImage
    let result: CGImage
    @State private var split: CGFloat = 0.5

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                pixelImage(result)
                    .frame(width: geo.size.width, height: geo.size.height)

                pixelImage(original)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: geo.size.width * split)
                    }

                Rectangle()
                    .fill(.white)
                    .frame(width: 2)
                    .position(x: geo.size.width * split, y: geo.size.height / 2)
                    .shadow(radius: 1)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        split = min(1, max(0, value.location.x / geo.size.width))
                    }
            )
        }
        .padding()
    }

    private func pixelImage(_ cg: CGImage) -> some View {
        Image(decorative: cg, scale: 1.0)
            .resizable()
            .interpolation(.none)
            .scaledToFit()
    }
}
