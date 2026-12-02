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
                if model.repeatEnabled, !model.isContinuous, !model.frameEnabled,
                    let image = model.image
                {
                    // Bounded unit → stamp it into the chosen lattice.
                    RepeatWorkspaceView(
                        tile: image, type: model.repeatType, ghostOpacity: 1.0, showGuides: false,
                        version: model.imageVersion, canvasSize: model.canvas
                    )
                    .padding()
                } else if let image = model.image {
                    // Single unit, a continuous all-over already rendered at canvas size, or the
                    // framed panel (composed in the model).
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
                    if model.kind == .knotwork {
                        Picker("Plate", selection: $model.knotworkPlateID) {
                            ForEach(KnotworkLibrary.plates) { Text($0.displayName).tag($0.id) }
                        }
                        Picker("Panel", selection: $model.knotworkPanelID) {
                            ForEach(KnotworkLibrary.panels(in: model.knotworkPlateID)) {
                                Text($0.displayName).tag($0.id)
                            }
                        }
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
                case .knotfield:
                    Section("Knot field") {
                        Picker("Preset", selection: $model.knotfieldPreset) {
                            ForEach(KnotFieldPresets.all) { Text($0.id).tag($0.id) }
                        }
                        Picker("Weave", selection: $model.knotfieldWeave) {
                            Text("Diagonal knots").tag("diagonal")
                            Text("Woven bars (plate 18)").tag("ortho")
                        }
                        if model.knotfieldWeave == "ortho" {
                            sliderRow("Group (bars/band)", $model.group, 1...3)
                        } else {
                            Picker("Wall", selection: $model.knotfieldWall) {
                                ForEach(KnotFieldPresets.walls, id: \.self) {
                                    Text($0.capitalized).tag($0)
                                }
                            }
                            sliderRow("Block (knot size)", $model.block, 1...6)
                        }
                        sliderRow("Period", $model.period, 32...96)
                        sliderRow("Thickness", $model.core, 6...28)
                        sliderRow("Casing", $model.casing, 0...10)
                        Toggle("Outline (hollow ribbon)", isOn: $model.knotfieldOutline)
                    }
                case .rosette, .knotwork:
                    EmptyView()  // rosette: folds/mirror; knotwork: plate/panel/palette — both in Pattern
                }
                Section("Repeat") {
                    Toggle("Tile this pattern", isOn: $model.repeatEnabled)
                    if model.repeatEnabled {
                        if model.isContinuous {
                            Text("Seamless all-over — the strands interweave across the canvas.")
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Picker("Layout", selection: $model.repeatType) {
                                ForEach(RepeatType.allCases) { Text($0.displayName).tag($0) }
                            }
                        }
                        sliderRow("Canvas", $model.canvas, 256...1024)
                    }
                }

                Section("Frame") {
                    Toggle("Frame this pattern", isOn: $model.frameEnabled)
                    if model.frameEnabled {
                        Text(
                            model.isContinuous
                                ? "The field fills the panel inside a frieze border with corner motifs."
                                : "Whole units fill the panel inside a frieze border (Repeat layout ignored)."
                        )
                        .font(.caption).foregroundStyle(.secondary)
                        sliderRow("Border width", $model.frameBorder, 16...128)
                        sliderRow("Inset", $model.frameInset, 0...96)
                        Picker("Border group", selection: $model.frameGroup) {
                            ForEach(GenerateModel.friezeGroups, id: \.self) { Text($0).tag($0) }
                        }
                        sliderRow("Border period", $model.framePeriod, 16...128)
                        if !model.repeatEnabled {
                            sliderRow("Canvas", $model.canvas, 256...1024)
                        }
                    }
                }

                Section("Color") {
                    Picker("Palette", selection: $model.paletteChoice) {
                        ForEach(CuratedPalette.allCases) {
                            Text($0.displayName).tag(GenerateModel.PaletteChoice.curated($0))
                        }
                        if !model.generatedPalettes.isEmpty {
                            Divider()
                            ForEach(model.generatedPalettes) {
                                Text($0.displayName).tag(GenerateModel.PaletteChoice.generated($0.id))
                            }
                        }
                    }

                    // OS-1: palettes from a theme. Explicit action (a local model takes seconds),
                    // never a live field — the model only drafts, the validated results land above.
                    HStack(spacing: 6) {
                        TextField("From a theme…", text: $model.themeInput)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { model.generatePalettes() }
                        Button(action: model.generatePalettes) {
                            if model.isGeneratingPalettes {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "sparkles")
                            }
                        }
                        .disabled(
                            model.isGeneratingPalettes
                                || model.themeInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    if let error = model.paletteError {
                        Text(error).font(.caption).foregroundStyle(.red)
                    } else {
                        Text("Colors proposed by your local Ollama, then validated.")
                            .font(.caption).foregroundStyle(.secondary)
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
        .onChange(of: model.kind) { _, newKind in
            // Entering the woven-field type: apply the selected preset so the controls match it.
            if newKind == .knotfield { model.applyKnotFieldPreset(model.knotfieldPreset) }
            model.scheduleRender()
        }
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
        .onChange(of: model.block) { _, _ in model.scheduleRender() }
        .onChange(of: model.group) { _, _ in model.scheduleRender() }
        .onChange(of: model.knotfieldOutline) { _, _ in model.scheduleRender() }
        .onChange(of: model.knotfieldWall) { _, _ in model.scheduleRender() }
        .onChange(of: model.knotfieldWeave) { _, _ in model.scheduleRender() }
        .onChange(of: model.knotfieldPreset) { _, newValue in
            model.applyKnotFieldPreset(newValue)  // sets period/block/core/casing/wall/outline
            model.scheduleRender()
        }
        .onChange(of: model.knotworkPlateID) { _, _ in
            // A different plate may not have the current panel — snap back to the first.
            model.knotworkPanelID = "01"
            model.scheduleRender()
        }
        .onChange(of: model.knotworkPanelID) { _, _ in model.scheduleRender() }
        .onChange(of: model.paletteChoice) { _, _ in model.scheduleRender() }
        // For continuous types, tiling and canvas size change the render size itself,
        // so they must re-request. (Bounded types stamp locally; no re-render needed.)
        // A framed panel is composed at canvas size whatever the type, so it always re-renders.
        .onChange(of: model.repeatEnabled) { _, _ in
            if model.isContinuous && !model.frameEnabled { model.scheduleRender() }
        }
        .onChange(of: model.canvas) { _, _ in
            if model.isContinuous || model.frameEnabled { model.scheduleRender() }
        }
        .onChange(of: model.frameEnabled) { _, _ in model.scheduleRender() }
        .onChange(of: model.frameBorder) { _, _ in if model.frameEnabled { model.scheduleRender() } }
        .onChange(of: model.frameInset) { _, _ in if model.frameEnabled { model.scheduleRender() } }
        .onChange(of: model.frameGroup) { _, _ in if model.frameEnabled { model.scheduleRender() } }
        .onChange(of: model.framePeriod) { _, _ in if model.frameEnabled { model.scheduleRender() } }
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
