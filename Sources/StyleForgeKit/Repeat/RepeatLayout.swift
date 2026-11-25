import Foundation

/// Where to stamp a tile to cover a canvas, for each repeat system. Pure integer
/// placement math — no drawing — so it's fully unit-testable.
public enum RepeatLayout {

    /// A single placement of the tile's top-left corner.
    public struct Placement: Sendable, Equatable {
        public let x: Int
        public let y: Int
        public init(x: Int, y: Int) {
            self.x = x
            self.y = y
        }
    }

    /// Origins covering `canvasW × canvasH` for the given repeat, with a one-cell
    /// margin so edges are filled. Shaped repeats use their underlying lattice
    /// (half-drop for ogee, half-brick for scallop); the cell mask is applied at
    /// draw time.
    public static func placements(
        _ type: RepeatType, tileW: Int, tileH: Int, canvasW: Int, canvasH: Int
    ) -> [Placement] {
        guard tileW > 0, tileH > 0 else { return [] }
        let cols = canvasW / tileW + 2
        let rows = canvasH / tileH + 2
        var result: [Placement] = []

        switch type {
        case .straight:
            for j in -1...rows {
                for i in -1...cols {
                    result.append(Placement(x: i * tileW, y: j * tileH))
                }
            }
        case .halfDrop, .ogee:
            for i in -1...cols {
                let drop = (abs(i) % 2 == 1) ? tileH / 2 : 0
                for j in -1...rows {
                    result.append(Placement(x: i * tileW, y: j * tileH + drop))
                }
            }
        case .halfBrick, .scallop:
            for j in -1...rows {
                let shift = (abs(j) % 2 == 1) ? tileW / 2 : 0
                for i in -1...cols {
                    result.append(Placement(x: i * tileW + shift, y: j * tileH))
                }
            }
        case .diamond:
            // Two interleaved grids offset by half a cell in both axes.
            for j in -1...rows {
                for i in -1...cols {
                    result.append(Placement(x: i * tileW, y: j * tileH))
                    result.append(Placement(x: i * tileW + tileW / 2, y: j * tileH + tileH / 2))
                }
            }
        }
        return result
    }

    /// The placement whose cell center is nearest the canvas center — the one the
    /// workspace shows at full opacity while the rest are ghosted.
    public static func centerPlacement(
        _ placements: [Placement], tileW: Int, tileH: Int, canvasW: Int, canvasH: Int
    ) -> Placement? {
        let cx = Double(canvasW) / 2, cy = Double(canvasH) / 2
        return placements.min { a, b in
            let da = hypot(Double(a.x) + Double(tileW) / 2 - cx, Double(a.y) + Double(tileH) / 2 - cy)
            let db = hypot(Double(b.x) + Double(tileW) / 2 - cx, Double(b.y) + Double(tileH) / 2 - cy)
            return da < db
        }
    }
}
