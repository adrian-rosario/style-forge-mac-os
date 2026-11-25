import StyleForgeKit
import SwiftUI

@MainActor
struct InspectorView: View {
    @Bindable var model: ForgeModel

    var body: some View {
        Form {
            Section("Pixel Size") {
                Slider(
                    value: Binding(
                        get: { Double(model.pixelScale) },
                        set: { model.pixelScale = Int($0) }),
                    in: 1...24, step: 1)
                Text("\(model.pixelScale)× blocks")
                    .font(.caption).foregroundStyle(.secondary).monospacedDigit()
            }

            Section("Palette") {
                Picker("Palette", selection: $model.paletteOption) {
                    ForEach(PaletteOption.all) { option in
                        Text(option.label).tag(option)
                    }
                }
                if model.paletteOption == .extract {
                    Stepper("Colors: \(model.extractColors)", value: $model.extractColors, in: 2...64)
                }
            }

            Section("Dither") {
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
            }

            Section("Color Cycle") {
                Toggle("Animate palette", isOn: $model.colorCycleEnabled)
                if model.colorCycleEnabled {
                    Slider(value: $model.cycleSpeed, in: 1...30)
                    Text("\(Int(model.cycleSpeed)) colors/sec")
                        .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                }
            }

            if let palette = model.resolvedPalette {
                Section("Palette Colors") {
                    PaletteSwatches(palette: palette)
                }
            }
        }
        .formStyle(.grouped)
        .disabled(!model.hasImage)
    }
}
