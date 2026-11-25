import Foundation

/// Generates Bayer threshold matrices for ordered dithering.
///
/// Built by the classic recursive doubling of the 2×2 base pattern. A matrix of
/// `order` N holds every value in `0 ..< N*N` exactly once; the normalized
/// `thresholds` form is what the dither step compares against.
public enum BayerMatrix {
    /// Integer Bayer matrix, `order`×`order`. `order` must be a power of two.
    public static func matrix(order: Int) -> [[Int]] {
        precondition(order >= 1 && (order & (order - 1)) == 0, "order must be a power of two")
        if order == 1 { return [[0]] }

        let half = matrix(order: order / 2)
        let h = order / 2
        var out = Array(repeating: Array(repeating: 0, count: order), count: order)
        for y in 0..<h {
            for x in 0..<h {
                let base = half[y][x] * 4
                out[y][x] = base + 0
                out[y][x + h] = base + 2
                out[y + h][x] = base + 3
                out[y + h][x + h] = base + 1
            }
        }
        return out
    }

    /// Normalized thresholds in (0, 1): `(value + 0.5) / order²`.
    public static func thresholds(order: Int) -> [[Double]] {
        let denom = Double(order * order)
        return matrix(order: order).map { row in
            row.map { (Double($0) + 0.5) / denom }
        }
    }
}
