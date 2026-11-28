import StyleForgeKit
import SwiftUI

/// The Generate pane: a live preview of a parametric pattern (weave/knot) on the
/// left, its controls on the right. Moving a slider re-renders via the service.
@MainActor
struct GenerateView: View {
    @Bindable var model: GenerateModel

    var body: some View {
        HSplitView {
            ZStack {
                if model.repeatEnabled, let image = model.image {
                    RepeatWorkspaceView(
                        tile: image, type: model.repeatType, ghostOpacity: 1.0, showGuides: false,
                        version: model.imageVersion, canvasSize: model.canvas
                    )
                    .padding()
                } else if let image = model.image {
                    Image(decorative: image, scale: 1.0)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .padding()
                } else {
                    ContentUnavailableView(
                        "Live Pattern", systemImage: "wand.and.stars",
                        description: Text(
                            "Pick a type and move the sliders. Needs the pattern-forge service running."))
                }
                if model.isRendering {
                    ProgressView().controlSize(.small)
                }
            }
            .frame(minWidth: 360, maxWidth: .infinity, maxHeight: .infinity)

            Form {
                Section("Pattern") {
                    Picker("Type", selection: $model.kind) {
                        ForEach(GenerateModel.Kind.allCases) { Text($0.displayName).tag($0) }
                    }
                    if model.kind == .geo {
                        Picker("Style", selection: $model.geoStyle) {
                            ForEach(GenerateModel.geoStyles, id: \.self) { Text($0.capitalized).tag($0) }
                        }
                    }
                    if model.kind == .frieze {
                        Picker("Group", selection: $model.friezeGroup) {
                            ForEach(GenerateModel.friezeGroups, id: \.self) { Text($0).tag($0) }
                        }
                    }
                    if model.kind == .rosette {
                        sliderRow("Folds", $model.folds, 3...16)
                        Toggle("Mirror", isOn: $model.rosetteMirror)
                    }
                    if model.kind == .field {
                        Picker("Motif", selection: $model.fieldMotif) {
                            ForEach(GenerateModel.fieldMotifs, id: \.self) { Text($0.capitalized).tag($0) }
                        }
                    }
                    if model.kind == .knot {
                        Toggle("Outline (drawn)", isOn: $model.knotOutline)
                    }
                    sliderRow("Size", $model.size, 128...512)
                }

                switch model.kind {
                case .interlace, .knot:
                    Section("Strands") {
                        sliderRow("Period", $model.period, 16...128)
                        sliderRow("Core", $model.core, 4...64)
                        sliderRow("Casing", $model.casing, 0...20)
                    }
                    if model.kind == .knot {
                        Section("Knot") {
                            sliderRow("Padding", $model.pad, 0...80)
                            TextField("Breaks (px,py,H; …)", text: $model.breaks)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                case .geo, .fret:
                    Section("Shape") {
                        sliderRow("Period", $model.period, 16...128)
                        sliderRow("Thickness", $model.thickness, 2...40)
                    }
                case .frieze:
                    Section("Shape") {
                        sliderRow("Period", $model.period, 16...128)
                    }
                case .field:
                    Section("Shape") {
                        sliderRow("Cell size", $model.cell, 4...24)
                    }
                case .rosette:
                    EmptyView()  // folds/mirror live in the Pattern section
                }
                Section("Repeat") {
                    Toggle("Tile this pattern", isOn: $model.repeatEnabled)
                    if model.repeatEnabled {
                        Picker("Layout", selection: $model.repeatType) {
                            ForEach(RepeatType.allCases) { Text($0.displayName).tag($0) }
                        }
                        sliderRow("Canvas", $model.canvas, 256...1024)
                    }
                }

                Section("Service") {
                    TextField("URL", text: $model.serviceURLString).textFieldStyle(.roundedBorder)
                    Button("Export PNG", action: model.exportImage).disabled(model.image == nil)
                    if let error = model.errorMessage {
                        Text(error).font(.caption).foregroundStyle(.red)
                    }
                }
            }
            .formStyle(.grouped)
            .frame(width: 280)
        }
        .onChange(of: model.kind) { _, _ in model.scheduleRender() }
        .onChange(of: model.period) { _, _ in model.scheduleRender() }
        .onChange(of: model.core) { _, _ in model.scheduleRender() }
        .onChange(of: model.casing) { _, _ in model.scheduleRender() }
        .onChange(of: model.pad) { _, _ in model.scheduleRender() }
        .onChange(of: model.breaks) { _, _ in model.scheduleRender() }
        .onChange(of: model.size) { _, _ in model.scheduleRender() }
        .onChange(of: model.geoStyle) { _, _ in model.scheduleRender() }
        .onChange(of: model.thickness) { _, _ in model.scheduleRender() }
        .onChange(of: model.folds) { _, _ in model.scheduleRender() }
        .onChange(of: model.rosetteMirror) { _, _ in model.scheduleRender() }
        .onChange(of: model.friezeGroup) { _, _ in model.scheduleRender() }
        .onChange(of: model.fieldMotif) { _, _ in model.scheduleRender() }
        .onChange(of: model.cell) { _, _ in model.scheduleRender() }
        .onChange(of: model.knotOutline) { _, _ in model.scheduleRender() }
        .task { if model.image == nil { model.scheduleRender() } }
    }

    @ViewBuilder
    private func sliderRow(
        _ label: String, _ value: Binding<Int>, _ range: ClosedRange<Int>
    )
        -> some View
    {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label)
                Spacer()
                Text("\(value.wrappedValue)").foregroundStyle(.secondary).monospacedDigit()
            }
            Slider(
                value: Binding(
                    get: { Double(value.wrappedValue) },
                    set: { value.wrappedValue = Int($0.rounded()) }),
                in: Double(range.lowerBound)...Double(range.upperBound))
        }
    }
}
