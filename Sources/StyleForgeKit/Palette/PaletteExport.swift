import Foundation

/// Serializes a palette to common swatch formats. Pure and deterministic.
public enum PaletteExport {
    /// GIMP `.gpl` palette (also read by Aseprite, Krita, and others).
    public static func gpl(_ palette: Palette, name: String = "Style Forge") -> String {
        var lines = ["GIMP Palette", "Name: \(name)", "Columns: 0", "#"]
        for c in palette.colors {
            lines.append("\(c.r) \(c.g) \(c.b)\t\(c.hex)")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// A plain list of `#RRGGBB` hex colors, one per line.
    public static func hexList(_ palette: Palette) -> String {
        palette.colors.map(\.hex).joined(separator: "\n") + "\n"
    }
}
