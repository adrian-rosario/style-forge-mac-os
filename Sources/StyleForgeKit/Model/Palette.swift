import Foundation

/// A named set of colors the image is quantized to.
public struct Palette: Sendable, Equatable, Identifiable {
    public let id: String  // stable slug, e.g. "game-boy"
    public let name: String  // display name, e.g. "Game Boy"
    public let colors: [RGBColor]

    public init(id: String, name: String, colors: [RGBColor]) {
        self.id = id
        self.name = name
        self.colors = colors
    }

    /// The palette color closest to `color` (squared-distance). Returns the input
    /// unchanged only if the palette is empty.
    public func nearest(to color: RGBColor) -> RGBColor {
        colors.min { $0.squaredDistance(to: color) < $1.squaredDistance(to: color) } ?? color
    }
}
