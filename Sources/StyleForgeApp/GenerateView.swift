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
                if let image = model.image {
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
                }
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
