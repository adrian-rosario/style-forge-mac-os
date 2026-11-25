import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct FixedPalettesTests {
    @Test func catalogCountsAreExpected() {
        #expect(FixedPalettes.oneBit.colors.count == 2)
        #expect(FixedPalettes.gameBoy.colors.count == 4)
        #expect(FixedPalettes.pico8.colors.count == 16)
        #expect(FixedPalettes.all.allSatisfy { !$0.colors.isEmpty })
    }

    @Test func lookupById() {
        #expect(FixedPalettes.palette(id: "pico-8")?.name == "PICO-8")
        #expect(FixedPalettes.palette(id: "nope") == nil)
    }

    @Test func nearestReturnsAPaletteColor() {
        let palette = FixedPalettes.gameBoy
        let near = palette.nearest(to: RGBColor(r: 10, g: 60, b: 10))
        #expect(palette.colors.contains(near))
    }
}
