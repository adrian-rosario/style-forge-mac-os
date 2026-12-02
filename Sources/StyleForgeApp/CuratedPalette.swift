import Foundation
import StyleForgeKit

/// Curated two-tone palettes applied across every generator — the knotwork panels recolor locally with
/// `fg`/`bg`, and the service generators receive the same pair as `fg=`/`bg=` hex options. One picker,
/// consistent "designed" color everywhere, instead of plain black-on-white.
enum CuratedPalette: String, CaseIterable, Identifiable, PaletteProviding {
    case inkOnCream
    case blackOnWhite
    case crimsonOnSand
    case tealOnShell
    case indigoOnBlush
    case forestOnParchment
    case oxbloodOnBone
    case slateOnFog

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .inkOnCream: "Ink on cream"
        case .blackOnWhite: "Black on white"
        case .crimsonOnSand: "Crimson on sand"
        case .tealOnShell: "Teal on shell"
        case .indigoOnBlush: "Indigo on blush"
        case .forestOnParchment: "Forest on parchment"
        case .oxbloodOnBone: "Oxblood on bone"
        case .slateOnFog: "Slate on fog"
        }
    }

    /// Foreground (strand/ink) hex, "RRGGBB" — no leading `#` (what the service expects).
    var fgHex: String {
        switch self {
        case .inkOnCream: "2E2A4F"
        case .blackOnWhite: "1A1A1A"
        case .crimsonOnSand: "7B1E28"
        case .tealOnShell: "14464F"
        case .indigoOnBlush: "3A2E6E"
        case .forestOnParchment: "1E3A2E"
        case .oxbloodOnBone: "5A1A1A"
        case .slateOnFog: "33404A"
        }
    }

    /// Background (paper) hex, "RRGGBB".
    var bgHex: String {
        switch self {
        case .inkOnCream: "EFE6D3"
        case .blackOnWhite: "FFFFFF"
        case .crimsonOnSand: "EDE2CC"
        case .tealOnShell: "F0ECE2"
        case .indigoOnBlush: "F3E3E7"
        case .forestOnParchment: "ECE8D8"
        case .oxbloodOnBone: "F2ECE0"
        case .slateOnFog: "E8EAEC"
        }
    }

    var fg: RGBColor { RGBColor(hex: fgHex)! }
    var bg: RGBColor { RGBColor(hex: bgHex)! }
}
