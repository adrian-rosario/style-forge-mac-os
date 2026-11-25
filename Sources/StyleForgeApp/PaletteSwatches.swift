import StyleForgeKit
import SwiftUI

/// A compact grid of the active palette's colors, so you can see what the image
/// was quantized to.
@MainActor
struct PaletteSwatches: View {
    let palette: Palette

    private let columns = [GridItem(.adaptive(minimum: 20, maximum: 26), spacing: 4)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(Array(palette.colors.enumerated()), id: \.offset) { _, color in
                RoundedRectangle(cornerRadius: 3)
                    .fill(swatchColor(color))
                    .frame(height: 20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3).strokeBorder(.quaternary, lineWidth: 0.5)
                    )
                    .help(color.hex)
            }
        }
    }

    private func swatchColor(_ c: StyleForgeKit.RGBColor) -> Color {
        Color(red: Double(c.r) / 255, green: Double(c.g) / 255, blue: Double(c.b) / 255)
    }
}
