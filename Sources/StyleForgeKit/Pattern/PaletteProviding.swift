import Foundation

/// What every generator and the local recolor need from a palette, regardless of where it came
/// from. `CuratedPalette` (the fixed app enum) and `GeneratedPalette` (a model draft that passed
/// validation) both conform, so the Generate pane can treat a picked palette the same either way:
/// the service generators receive `fgHex`/`bgHex`, the knotwork recolor uses `fg`/`bg`.
public protocol PaletteProviding: Sendable {
    /// Label shown in the palette picker.
    var displayName: String { get }
    /// Foreground hex, "RRGGBB" (no `#`).
    var fgHex: String { get }
    /// Background hex, "RRGGBB" (no `#`).
    var bgHex: String { get }
    /// Foreground as a working color (local recolor path).
    var fg: RGBColor { get }
    /// Background as a working color.
    var bg: RGBColor { get }
}
