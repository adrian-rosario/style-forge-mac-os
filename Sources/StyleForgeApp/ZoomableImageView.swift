import CoreGraphics
import StyleForgeKit
import SwiftUI

/// A crisp, zoomable/pannable view of the result for inspecting individual pixels.
/// Pinch (or the on-screen controls) to zoom 1×…32×, drag to pan, double-tap to
/// reset. Nearest-neighbor throughout so pixels stay sharp when magnified.
@MainActor
struct ZoomableImageView: View {
    let image: CGImage

    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        Image(decorative: image, scale: 1.0)
            .resizable()
            .interpolation(.none)
            .scaledToFit()
            .scaleEffect(scale)
            .offset(offset)
            .gesture(
                MagnifyGesture()
                    .onChanged { value in
                        scale = CGFloat(ZoomMath.clampScale(Double(lastScale * value.magnification)))
                    }
                    .onEnded { _ in lastScale = scale }
            )
            .simultaneousGesture(
                DragGesture()
                    .onChanged { value in
                        offset = CGSize(
                            width: lastOffset.width + value.translation.width,
                            height: lastOffset.height + value.translation.height)
                    }
                    .onEnded { _ in lastOffset = offset }
            )
            .onTapGesture(count: 2) { reset() }
            .clipped()
            .contentShape(Rectangle())
            .overlay(alignment: .bottomTrailing) {
                HStack(spacing: 4) {
                    Button {
                        zoom(by: 1 / 1.6)
                    } label: {
                        Image(systemName: "minus.magnifyingglass")
                    }
                    Button(action: reset) {
                        Image(systemName: "arrow.up.left.and.down.right.magnifyingglass")
                    }
                    Button {
                        zoom(by: 1.6)
                    } label: {
                        Image(systemName: "plus.magnifyingglass")
                    }
                    Text("\(Int(scale))×").font(.caption).monospacedDigit().frame(width: 28)
                }
                .buttonStyle(.bordered)
                .padding(8)
            }
    }

    private func zoom(by factor: CGFloat) {
        withAnimation(.easeInOut(duration: 0.15)) {
            scale = CGFloat(ZoomMath.clampScale(Double(scale * factor)))
            lastScale = scale
        }
    }

    private func reset() {
        withAnimation(.easeInOut(duration: 0.2)) {
            scale = 1
            lastScale = 1
            offset = .zero
            lastOffset = .zero
        }
    }
}
