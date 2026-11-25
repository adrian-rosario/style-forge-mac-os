import Foundation

/// Procedural alpha masks for the shaped repeat cells (beta). A mask is a flat
/// `width × height` array of 0…1 coverage; the renderer clips the tile to it and
/// lays the cells out on their lattice (ogee → half-drop, scallop → half-brick)
/// so the shapes interlock. Pure and testable.
public enum CellMask {

    /// Coverage mask for a repeat type. Non-shaped types return a full (all-1) mask.
    public static func mask(_ type: RepeatType, width: Int, height: Int) -> [Double] {
        guard width > 0, height > 0 else { return [] }
        switch type {
        case .ogee: return ogee(width, height)
        case .scallop: return scallop(width, height)
        default: return [Double](repeating: 1.0, count: width * height)
        }
    }

    /// A dome / scale: a half-ellipse filling the cell, wide at the top.
    static func scallop(_ w: Int, _ h: Int) -> [Double] {
        var m = [Double](repeating: 0, count: w * h)
        let cx = Double(w) / 2
        for y in 0..<h {
            let ny = (Double(y) + 0.5) / Double(h)
            for x in 0..<w {
                let nx = (Double(x) + 0.5 - cx) / (Double(w) / 2)
                m[y * w + x] = (nx * nx + ny * ny <= 1.0) ? 1.0 : 0.0
            }
        }
        return m
    }

    /// A vertical pointed oval (ogee): full width at mid-height, pinched to points
    /// at top and bottom so cells nest in a half-drop.
    static func ogee(_ w: Int, _ h: Int) -> [Double] {
        var m = [Double](repeating: 0, count: w * h)
        let cx = Double(w) / 2
        for y in 0..<h {
            let half = (Double(w) / 2) * sin(Double.pi * (Double(y) + 0.5) / Double(h))
            for x in 0..<w {
                m[y * w + x] = (abs(Double(x) + 0.5 - cx) <= half) ? 1.0 : 0.0
            }
        }
        return m
    }
}
