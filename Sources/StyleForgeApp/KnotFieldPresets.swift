import Foundation

/// Curated starting points for the woven-knot field (TILE-A). Each is a named bundle of
/// knotfield parameters chosen by eye to give a *distinct* good knot — so you pick
/// "Ring weave" rather than dialing Block/Wall by hand. Sliders still fine-tune afterward.
struct KnotFieldPreset: Identifiable, Hashable {
    let id: String  // the display name
    let period: Int
    let block: Int
    let core: Int
    let casing: Int
    let wall: String  // checker | rows | cols | diagonal (diagonal weave only)
    let weave: String  // "diagonal" (45° plait) or "ortho" (straight woven bars → plate 18)
    let group: Int  // ortho only: bars per band (2 = plate-18 doubled bars)
    let outline: Bool
}

enum KnotFieldPresets {
    static let all: [KnotFieldPreset] = [
        // Orthogonal weaves — the plate-18 family (straight woven bars).
        KnotFieldPreset(
            id: "Woven squares", period: 64, block: 2, core: 11, casing: 3, wall: "checker",
            weave: "ortho", group: 2, outline: false),
        KnotFieldPreset(
            id: "Open basket", period: 40, block: 2, core: 14, casing: 3, wall: "checker",
            weave: "ortho", group: 1, outline: false),
        // Diagonal knots — the 45° plaitwork family.
        KnotFieldPreset(
            id: "Square knot", period: 64, block: 2, core: 16, casing: 3, wall: "checker",
            weave: "diagonal", group: 1, outline: false),
        KnotFieldPreset(
            id: "Ring weave", period: 48, block: 3, core: 14, casing: 3, wall: "checker",
            weave: "diagonal", group: 1, outline: false),
        KnotFieldPreset(
            id: "Barred", period: 64, block: 2, core: 16, casing: 3, wall: "rows",
            weave: "diagonal", group: 1, outline: false),
        KnotFieldPreset(
            id: "Diagonal lattice", period: 64, block: 2, core: 16, casing: 3, wall: "diagonal",
            weave: "diagonal", group: 1, outline: false),
        KnotFieldPreset(
            id: "Fine mesh", period: 36, block: 2, core: 11, casing: 2, wall: "checker",
            weave: "diagonal", group: 1, outline: false),
        KnotFieldPreset(
            id: "Bold square", period: 64, block: 2, core: 24, casing: 4, wall: "checker",
            weave: "diagonal", group: 1, outline: true),
    ]

    static let walls = ["checker", "rows", "cols", "diagonal"]
    static let weaves = ["diagonal", "ortho"]
    static let defaultID = all.first?.id ?? "Woven squares"
    static func find(_ id: String) -> KnotFieldPreset? { all.first { $0.id == id } }
}
