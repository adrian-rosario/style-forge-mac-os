import Foundation

/// An 8-bit-per-channel RGB color — the engine's working color type.
///
/// Kept small and `Sendable` so it flows freely across the pipeline and is easy
/// to test. Distance uses squared Euclidean in RGB: naive perceptually, but fast
/// and good enough for nearest-palette matching (a weighted/Lab metric can slot
/// in later behind the same call).
public struct RGBColor: Sendable, Equatable, Hashable {
    public let r: UInt8
    public let g: UInt8
    public let b: UInt8

    public init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }

    /// Squared Euclidean distance to another color (0...195075).
    public func squaredDistance(to other: RGBColor) -> Int {
        let dr = Int(r) - Int(other.r)
        let dg = Int(g) - Int(other.g)
        let db = Int(b) - Int(other.b)
        return dr * dr + dg * dg + db * db
    }
}

extension RGBColor {
    /// Parse `#RRGGBB` or `RRGGBB` (case-insensitive). Returns nil if malformed.
    public init?(hex: String) {
        var s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        s = s.uppercased()
        guard s.count == 6, let value = Int(s, radix: 16) else { return nil }
        self.init(
            r: UInt8((value >> 16) & 0xFF),
            g: UInt8((value >> 8) & 0xFF),
            b: UInt8(value & 0xFF))
    }

    /// `#RRGGBB`.
    public var hex: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }
}
