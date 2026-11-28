import StyleForgeKit
import SwiftUI

@MainActor
struct ContentView: View {
    @Bindable var model: ForgeModel
    @Bindable var generate: GenerateModel
    @State private var mode: AppMode = .pixelate

    enum AppMode: String, CaseIterable, Identifiable {
        case pixelate = "Pixelate"
        case generate = "Generate"
        var id: String { rawValue }
    }

    var body: some View {
        Group {
            switch mode {
            case .pixelate:
                HSplitView {
                    ImageCanvas(model: model)
                        .frame(minWidth: 480)
                    InspectorView(model: model)
                        .frame(width: 280)
                }
            case .generate:
                GenerateView(model: generate)
            }
        }
        // Pixelate render triggers (read each value so Observation tracks it).
        .onChange(of: model.pixelScale) { _, _ in model.scheduleRender() }
        .onChange(of: model.paletteOption) { _, _ in model.scheduleRender() }
        .onChange(of: model.extractColors) { _, _ in model.scheduleRender() }
        .onChange(of: model.ditherMode) { _, _ in model.scheduleRender() }
        .onChange(of: model.ditherStrength) { _, _ in model.scheduleRender() }
        .onChange(of: model.gammaCorrect) { _, _ in model.scheduleRender() }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Mode", selection: $mode) {
                    ForEach(AppMode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            if mode == .pixelate {
                ToolbarItemGroup {
                    Button {
                        model.openWithPanel()
                    } label: {
                        Label("Open", systemImage: "photo")
                    }
                    .help("Open an image")

                    Button {
                        model.scheduleRender()
                    } label: {
                        Label("Regenerate", systemImage: "arrow.clockwise")
                    }
                    .help("Re-render the preview")
                    .disabled(!model.hasImage)

                    Button {
                        model.exportWithPanel()
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.down")
                    }
                    .help("Export the result as PNG")
                    .disabled(model.outputImage == nil)

                    Button {
                        model.exportPaletteWithPanel()
                    } label: {
                        Label("Export Palette", systemImage: "paintpalette")
                    }
                    .help("Export the palette as a .gpl file")
                    .disabled(model.resolvedPalette == nil)
                }
            }
        }
        .navigationTitle("Style Forge")
    }
}
