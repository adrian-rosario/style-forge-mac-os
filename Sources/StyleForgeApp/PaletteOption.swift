import StyleForgeKit

/// The palette choice surfaced in the inspector — extract from the image, or a
/// named built-in palette. Maps to the engine's `PaletteMode`.
enum PaletteOption: Hashable, Identifiable {
    case extract
    case fixed(id: String, name: String)

    var id: String {
        switch self {
        case .extract: "extract"
        case .fixed(let id, _): id
        }
    }

    var label: String {
        switch self {
        case .extract: "Extract from image"
        case .fixed(_, let name): name
        }
    }

    static var all: [PaletteOption] {
        [.extract] + FixedPalettes.all.map { .fixed(id: $0.id, name: $0.name) }
    }
}
