import StyleForgeKit
import SwiftUI

@MainActor
struct InspectorView: View {
    @Bindable var model: ForgeModel

    // Collapsible sections — the basics open, the rest tucked away to tame the scroll.
    @State private var showPixel = true
    @State private var showPalette = true
    @State private var showDither = true
    @State private var showCycle = false
    @State private var showColors = false
    @State private var showPattern = false
    @State private var showRepeat = false

    var body: some View {
        Form {
            DisclosureGroup("Pixel Size", isExpanded: $showPixel) {
                Slider(
                    value: Binding(
                        get: { Double(model.pixelScale) },
                        set: { model.pixelScale = Int($0) }),
                    in: 1...24, step: 1)
                Text("\(model.pixelScale)× blocks")
                    .font(.caption).foregroundStyle(.secondary).monospacedDigit()
            }

            DisclosureGroup("Palette", isExpanded: $showPalette) {
                Picker("Palette", selection: $model.paletteOption) {
                    ForEach(PaletteOption.all) { option in
                        Text(option.label).tag(option)
                    }
                }
                if model.paletteOption == .extract {
                    Stepper("Colors: \(model.extractColors)", value: $model.extractColors, in: 2...64)
                }
            }

            DisclosureGroup("Dither", isExpanded: $showDither) {
                Picker("Mode", selection: $model.ditherMode) {
                    ForEach(DitherMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                if model.ditherMode != .none {
                    Slider(value: $model.ditherStrength, in: 0...1)
                    Text("Strength \(Int(model.ditherStrength * 100))%")
                        .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                }
                Toggle("Gamma-correct", isOn: $model.gammaCorrect)
                Text("Dither in linear light (more color-accurate)")
                    .font(.caption).foregroundStyle(.secondary)
            }

            DisclosureGroup("Color Cycle", isExpanded: $showCycle) {
                Toggle(
                    "Animate palette",
                    isOn: Binding(
                        get: { model.colorCycleEnabled },
                        set: { model.setCycle(enabled: $0) }))

                if model.colorCycleEnabled {
                    HStack {
                        Button(model.cycleRunning ? "Pause" : "Play") {
                            if model.cycleRunning { model.pauseCycle() } else { model.playCycle() }
                        }
                        Spacer()
                        Button("Export Frame", action: model.exportCycleFrame)
                        Button("Export GIF", action: model.exportCycleGIF)
                    }

                    Slider(value: $model.cycleSpeed, in: 1...30)
                    Text("\(Int(model.cycleSpeed)) colors/sec")
                        .font(.caption).foregroundStyle(.secondary).monospacedDigit()

                    if let count = model.resolvedPalette?.colors.count, count > 1 {
                        let frame = ((model.cycleOffset % count) + count) % count
                        Slider(
                            value: Binding(
                                get: { Double(frame) },
                                set: {
                                    model.pauseCycle(); model.cycleOffset = Int($0)
                                }),
                            in: 0...Double(count - 1), step: 1)
                        Text("Frame \(frame + 1) / \(count) — pause, scrub, then Export Frame")
                            .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                    }
                }
            }

            if let palette = model.resolvedPalette {
                DisclosureGroup("Palette Colors", isExpanded: $showColors) {
                    PaletteSwatches(palette: palette)
                }
            }

            DisclosureGroup("Pattern Maker", isExpanded: $showPattern) {
                TextField("Service URL", text: $model.serviceURLString)
                    .textFieldStyle(.roundedBorder)
                Picker("Mode", selection: $model.patternMode) {
                    Text("Offset").tag("OFFSET")
                    Text("Mirror").tag("MIRROR")
                    Text("Edge blend").tag("EDGE_BLEND")
                }
                Slider(value: $model.patternBlend, in: 0...1)
                Text("Blend \(Int(model.patternBlend * 100))%")
                    .font(.caption).foregroundStyle(.secondary).monospacedDigit()

                Picker("Repeat group", selection: $model.patternGroup) {
                    Text("None (seamless)").tag("")
                    Text("p1").tag("p1")
                    Text("p2").tag("p2")
                    Text("pm").tag("pm")
                    Text("pmm").tag("pmm")
                    Text("p4").tag("p4")
                    Text("p4m").tag("p4m")
                }
                if !model.patternGroup.isEmpty {
                    Text("Wallpaper tiling — needs the pro engine running.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Button(action: model.generatePattern) {
                    if model.isMakingPattern {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Make Pattern from Selection")
                    }
                }
                .disabled(model.selectedRegion == nil || model.isMakingPattern)

                if let region = model.selectedRegion {
                    Text(
                        "Region \(Int(region.width))×\(Int(region.height)) at (\(Int(region.minX)), \(Int(region.minY)))"
                    )
                    .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Switch the canvas to Pattern and drag to select.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if let error = model.patternError {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
                if let engine = model.activeEngineName {
                    Text("Tiled by \(engine)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if let tile = model.patternTile {
                    PatternPreviewView(tile: tile)
                        .frame(height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }

            if model.patternTile != nil {
                DisclosureGroup("Repeat", isExpanded: $showRepeat) {
                    Picker("Type", selection: $model.repeatType) {
                        ForEach(RepeatType.allCases) { Text($0.displayName).tag($0) }
                    }
                    Toggle("Show center guide", isOn: $model.repeatGuides)
                    Slider(value: $model.repeatGhost, in: 0...1)
                    Text("Neighbor ghosting \(Int(model.repeatGhost * 100))%")
                        .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                    Text("Switch the canvas to Repeat to preview.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button("Export Swatch", action: model.exportRepeatSwatch)
                }
            }
        }
        .formStyle(.grouped)
        .disabled(!model.hasImage)
    }
}
