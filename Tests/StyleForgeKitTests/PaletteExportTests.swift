import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct PaletteExportTests {
    private let palette = Palette(
        id: "t", name: "T",
        colors: [RGBColor(r: 255, g: 0, b: 0), RGBColor(r: 0, g: 255, b: 0)])

    @Test func gplHasHeaderAndALinePerColor() {
        let gpl = PaletteExport.gpl(palette, name: "Test")
        #expect(gpl.hasPrefix("GIMP Palette"))
        #expect(gpl.contains("Name: Test"))
        #expect(gpl.contains("255 0 0\t#FF0000"))
        #expect(gpl.contains("0 255 0\t#00FF00"))
    }

    @Test func hexListHasALinePerColor() {
        let lines = PaletteExport.hexList(palette).split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines.first == "#FF0000")
        #expect(lines.last == "#00FF00")
    }
}
