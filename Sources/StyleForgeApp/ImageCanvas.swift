import CoreGraphics
import SwiftUI

@MainActor
struct ImageCanvas: View {
    @Bindable var model: ForgeModel
    @State private var isDropTargeted = false

    var body: some View {
        ZStack {
            if let image = displayImage {
                Image(decorative: image, scale: 1.0)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .padding()
            } else {
                ContentUnavailableView(
                    "No Image", systemImage: "photo",
                    description: Text("Open an image, or drag one here, to pixelate it."))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            model.openImage(at: url)
            return true
        } isTargeted: {
            isDropTargeted = $0
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.accentColor, lineWidth: 3)
                    .padding(6)
            }
        }
        .overlay(alignment: .bottom) {
            if model.hasImage {
                Toggle("Show Original", isOn: $model.showOriginal)
                    .toggleStyle(.button)
                    .padding(8)
            }
        }
    }

    private var displayImage: CGImage? {
        model.showOriginal ? model.sourceImage : (model.outputImage ?? model.sourceImage)
    }
}
