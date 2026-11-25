import CoreGraphics
import SwiftUI

enum CanvasMode: String, CaseIterable, Identifiable {
    case result = "Result"
    case split = "Split"
    case original = "Original"
    case pattern = "Pattern"
    var id: String { rawValue }
}

@MainActor
struct ImageCanvas: View {
    @Bindable var model: ForgeModel
    @State private var isDropTargeted = false
    @State private var mode: CanvasMode = .result

    var body: some View {
        ZStack {
            content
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
            if model.hasImage, model.outputImage != nil {
                Picker("View", selection: $mode) {
                    ForEach(CanvasMode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .padding(8)
            }
        }
    }

    @ViewBuilder private var content: some View {
        if model.colorCycleEnabled, let source = model.cycleSource {
            CyclingImageView(source: source, offset: model.cycleOffset)
                .padding()
        } else if mode == .pattern {
            if let result = model.outputImage {
                RegionSelectCanvas(image: result, selection: $model.selectedRegion)
                    .padding()
            } else {
                ContentUnavailableView(
                    "No Image", systemImage: "photo",
                    description: Text("Open an image to pixelate, then select a region to tile."))
            }
        } else if let original = model.sourceImage, let result = model.outputImage {
            switch mode {
            case .result: pixelImage(result)
            case .original: pixelImage(original)
            case .split: BeforeAfterCanvas(original: original, result: result)
            case .pattern: EmptyView()  // handled above
            }
        } else if let only = model.outputImage ?? model.sourceImage {
            pixelImage(only)
        } else {
            ContentUnavailableView(
                "No Image", systemImage: "photo",
                description: Text("Open an image, or drag one here, to pixelate it."))
        }
    }

    private func pixelImage(_ cg: CGImage) -> some View {
        Image(decorative: cg, scale: 1.0)
            .resizable()
            .interpolation(.none)
            .scaledToFit()
            .padding()
    }
}
