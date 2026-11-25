import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct PaletteExtractorTests {
    private let black = RGBColor(r: 0, g: 0, b: 0)
    private let white = RGBColor(r: 255, g: 255, b: 255)

    @Test func twoColorImageYieldsThoseTwoColors() {
        let pixels = Array(repeating: black, count: 10) + Array(repeating: white, count: 10)
        let palette = PaletteExtractor.medianCut(pixels, colorCount: 2)
        #expect(palette.colors.count == 2)
        #expect(palette.colors.contains(black))
        #expect(palette.colors.contains(white))
    }

    @Test func emptyInputYieldsEmptyPalette() {
        #expect(PaletteExtractor.medianCut([], colorCount: 4).colors.isEmpty)
    }

    @Test func doesNotExceedDistinctColors() {
        let pixels = [black, RGBColor(r: 128, g: 128, b: 128), white]
        let palette = PaletteExtractor.medianCut(pixels, colorCount: 8)
        #expect((1...3).contains(palette.colors.count))
    }
}
