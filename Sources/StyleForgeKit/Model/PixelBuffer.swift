import Foundation

/// A simple row-major grid of `RGBColor` — the engine's in-memory image type.
///
/// Platform image ↔ buffer conversion (CGImage/NSImage) is the app's job; the
/// engine works only on this, so every pipeline step is testable without a GPU
/// or a window. RGB only for now (opaque); alpha can come later.
public struct PixelBuffer: Sendable, Equatable {
    public let width: Int
    public let height: Int
    public private(set) var pixels: [RGBColor]

    public init(width: Int, height: Int, pixels: [RGBColor]) {
        precondition(width >= 0 && height >= 0, "dimensions must be non-negative")
        precondition(pixels.count == width * height, "pixel count must equal width * height")
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    public subscript(x: Int, y: Int) -> RGBColor {
        get { pixels[y * width + x] }
        set { pixels[y * width + x] = newValue }
    }
}
