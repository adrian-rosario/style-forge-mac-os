import Foundation

/// How quantization error is distributed when snapping colors to the palette.
public enum DitherMode: String, Sendable, CaseIterable, Identifiable {
    case none  // hard snap, no dithering
    case ordered  // Bayer threshold matrix
    case floydSteinberg  // error diffusion
    case atkinson  // error diffusion (classic early-Mac look)

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: "None"
        case .ordered: "Ordered (Bayer)"
        case .floydSteinberg: "Floyd–Steinberg"
        case .atkinson: "Atkinson"
        }
    }
}

/// How the target palette is chosen.
public enum PaletteMode: Sendable, Equatable {
    case fixed(Palette)  // snap to a named palette (Game Boy, PICO-8, …)
    case extract(colorCount: Int)  // derive a palette from the image (median-cut)
}
