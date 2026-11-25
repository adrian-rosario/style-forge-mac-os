import Foundation

/// Neighbor weights for error-diffusion dithering: each entry spreads a fraction
/// of a pixel's quantization error to a nearby not-yet-processed pixel.
struct ErrorDiffusionKernel {
    let weights: [(dx: Int, dy: Int, weight: Double)]

    static let floydSteinberg = ErrorDiffusionKernel(weights: [
        (1, 0, 7.0 / 16), (-1, 1, 3.0 / 16), (0, 1, 5.0 / 16), (1, 1, 1.0 / 16),
    ])

    /// Atkinson spreads only 6/8 of the error (1/8 to each of six neighbors) and
    /// drops the rest — the classic high-contrast early-Mac look.
    static let atkinson = ErrorDiffusionKernel(weights: [
        (1, 0, 1.0 / 8), (2, 0, 1.0 / 8),
        (-1, 1, 1.0 / 8), (0, 1, 1.0 / 8), (1, 1, 1.0 / 8),
        (0, 2, 1.0 / 8),
    ])
}
