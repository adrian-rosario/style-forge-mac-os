import Foundation

/// Metadata for the curated knotwork-panel library — just the plate names and panel counts the UI
/// needs for its pickers. The actual artwork lives in the Pro service (the designed-tile library is a
/// Pro asset), so the app fetches a recolored panel over the service with `type=motif&plate=&panel=`
/// rather than bundling the tiles. No images ship in this public app.
enum KnotworkLibrary {

    /// One source sheet's worth of panels. `id` is the service plate key; `provenance` is the plate it
    /// was sliced from (a note, not shown as the feature name).
    struct Plate: Identifiable, Hashable {
        let id: String  // "plate18" — the service `plate=` key
        let displayName: String
        let count: Int
        let provenance: String
    }

    struct Panel: Identifiable, Hashable {
        let id: String  // "01" … (1-based index, zero-padded) — the service `panel=` sends the number
        let displayName: String
    }

    static let plates: [Plate] = [
        Plate(id: "plate18", displayName: "Square knots", count: 12, provenance: "reference plate 18"),
        Plate(id: "plate20", displayName: "Stars & knots", count: 12, provenance: "reference plate 20"),
        Plate(id: "plate04", displayName: "Medallions", count: 12, provenance: "reference plate 04"),
    ]

    static let defaultPlateID = plates.first?.id ?? "plate18"

    static func plate(_ id: String) -> Plate? { plates.first { $0.id == id } }

    static func panels(in plateID: String) -> [Panel] {
        let count = plate(plateID)?.count ?? 0
        return (1...max(1, count)).map {
            Panel(id: String(format: "%02d", $0), displayName: "Knotwork \($0)")
        }
    }
}
