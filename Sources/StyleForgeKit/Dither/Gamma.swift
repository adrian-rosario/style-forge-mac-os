import Foundation

/// sRGB ↔ linear-light conversion (the standard sRGB transfer function). Dithering
/// and palette-nearest decisions are physically correct only in linear light; this
/// is what `gammaCorrect` dithering works in.
public enum Gamma {

    /// sRGB byte (0…255) → linear light (0…1).
    public static func toLinear(_ value: UInt8) -> Double {
        let s = Double(value) / 255.0
        return s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
    }

    /// Linear light (0…1, clamped) → sRGB byte (0…255).
    public static func toByte(_ linear: Double) -> UInt8 {
        let c = min(1.0, max(0.0, linear))
        let s = c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1.0 / 2.4) - 0.055
        return UInt8(min(255, max(0, (s * 255).rounded())))
    }
}
