import Foundation

/// A two-tone palette proposed by the local model (OS-1). Interchangeable with the app's
/// `CuratedPalette` at the point of use: both expose `fgHex`/`bgHex` ("RRGGBB", no `#`, what the
/// service expects) and `fg`/`bg` (`RGBColor`, for the local recolor path).
///
/// A value only ever reaches here through `PaletteResponseParser`, which has already validated the
/// hex with `RGBColor(hex:)` — the model drafts, that validator decides. The `fg`/`bg` accessors
/// still fall back to a safe default rather than force-unwrap, so a directly-constructed value with
/// bad hex can never crash a render.
public struct GeneratedPalette: Sendable, Equatable, Hashable, Identifiable, PaletteProviding {
    /// A short human label for the picker (e.g. "Autumn ember").
    public let name: String
    /// Foreground (strand/ink) hex, canonical "RRGGBB" — no leading `#`.
    public let fgHex: String
    /// Background (paper) hex, canonical "RRGGBB".
    public let bgHex: String

    public init(name: String, fgHex: String, bgHex: String) {
        self.name = name
        self.fgHex = fgHex
        self.bgHex = bgHex
    }

    /// Stable identity for a SwiftUI picker: the color pair itself, so the same two tones under a
    /// different label don't double up a list the user scans by swatch.
    public var id: String { "\(fgHex)-\(bgHex)" }

    public var displayName: String { name }

    public var fg: RGBColor { RGBColor(hex: fgHex) ?? RGBColor(r: 0, g: 0, b: 0) }
    public var bg: RGBColor { RGBColor(hex: bgHex) ?? RGBColor(r: 255, g: 255, b: 255) }
}
