import CoreGraphics
import SwiftUI

/// Shows the result image and lets the user drag a rectangle to select a region.
/// The selection is reported in **image-pixel** coordinates (what the service
/// crops), independent of how the image is scaled to fit on screen.
@MainActor
struct RegionSelectCanvas: View {
    let image: CGImage
    @Binding var selection: CGRect?

    @State private var dragStart: CGPoint?

    var body: some View {
        GeometryReader { geo in
            let scale = min(
                geo.size.width / CGFloat(image.width), geo.size.height / CGFloat(image.height))
            let fittedWidth = CGFloat(image.width) * scale
            let fittedHeight = CGFloat(image.height) * scale

            ZStack(alignment: .topLeading) {
                Image(decorative: image, scale: 1.0)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: fittedWidth, height: fittedHeight)

                if let sel = selection {
                    Rectangle()
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                        .background(Color.accentColor.opacity(0.15))
                        .frame(width: sel.width * scale, height: sel.height * scale)
                        .offset(x: sel.minX * scale, y: sel.minY * scale)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if dragStart == nil { dragStart = value.startLocation }
                        selection = Self.imageRect(
                            dragStart ?? value.startLocation, value.location,
                            scale: scale, width: image.width, height: image.height)
                    }
                    .onEnded { _ in dragStart = nil }
            )
        }
    }

    /// Convert two on-screen drag points into an integer region in image pixels.
    static func imageRect(
        _ a: CGPoint, _ b: CGPoint, scale: CGFloat, width: Int, height: Int
    ) -> CGRect {
        func clampX(_ v: CGFloat) -> CGFloat { min(max(v / scale, 0), CGFloat(width)) }
        func clampY(_ v: CGFloat) -> CGFloat { min(max(v / scale, 0), CGFloat(height)) }
        let x0 = clampX(min(a.x, b.x)), x1 = clampX(max(a.x, b.x))
        let y0 = clampY(min(a.y, b.y)), y1 = clampY(max(a.y, b.y))
        return CGRect(
            x: floor(x0), y: floor(y0), width: floor(x1 - x0), height: floor(y1 - y0))
    }
}
