import Foundation

/// Built-in named palettes to snap an image to. Hand-picked classics; more can be
/// added without touching the pipeline.
public enum FixedPalettes {
    public static let oneBit = Palette(
        id: "1-bit", name: "1-Bit", colors: hexes(["000000", "FFFFFF"]))

    public static let gameBoy = Palette(
        id: "game-boy", name: "Game Boy",
        colors: hexes(["0F380F", "306230", "8BAC0F", "9BBC0F"]))

    public static let cga = Palette(
        id: "cga", name: "CGA",
        colors: hexes(["000000", "55FFFF", "FF55FF", "FFFFFF"]))

    public static let pico8 = Palette(
        id: "pico-8", name: "PICO-8",
        colors: hexes([
            "000000", "1D2B53", "7E2553", "008751", "AB5236", "5F574F", "C2C3C7", "FFF1E8",
            "FF004D", "FFA300", "FFEC27", "00E436", "29ADFF", "83769C", "FF77A8", "FFCCAA",
        ]))

    public static let sweetie16 = Palette(
        id: "sweetie-16", name: "Sweetie 16",
        colors: hexes([
            "1A1C2C", "5D275D", "B13E53", "EF7D57", "FFCD75", "A7F070", "38B764", "257179",
            "29366F", "3B5DC9", "41A6F6", "73EFF7", "F4F4F4", "94B0C2", "566C86", "333C57",
        ]))

    /// Every built-in palette, in display order.
    public static let all: [Palette] = [oneBit, gameBoy, cga, pico8, sweetie16]

    /// Look up a built-in palette by its stable id.
    public static func palette(id: String) -> Palette? {
        all.first { $0.id == id }
    }

    // Literal hex strings here are known-valid, so force-unwrap is intentional.
    private static func hexes(_ list: [String]) -> [RGBColor] {
        list.map { RGBColor(hex: $0)! }
    }
}
