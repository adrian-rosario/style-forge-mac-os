import Foundation

/// Pure helpers for the zoom view, kept out of the UI so the rules are testable.
public enum ZoomMath {
    public static let minScale = 1.0
    public static let maxScale = 32.0

    /// Clamp a zoom scale to the allowed range.
    public static func clampScale(
        _ scale: Double, min minV: Double = minScale, max maxV: Double = maxScale
    ) -> Double {
        Swift.min(maxV, Swift.max(minV, scale))
    }
}
