import Testing

@testable import StyleForgeKit

@Suite struct PaletteCycleTests {
    private let palette = Palette(
        id: "p", name: "P",
        colors: [
            RGBColor(r: 10, g: 0, b: 0),
            RGBColor(r: 20, g: 0, b: 0),
            RGBColor(r: 30, g: 0, b: 0),
        ])

    private func image() -> PixelBuffer {
        PixelBuffer(
            width: 3, height: 1,
            pixels: [
                RGBColor(r: 10, g: 0, b: 0),
                RGBColor(r: 20, g: 0, b: 0),
                RGBColor(r: 30, g: 0, b: 0),
            ])
    }

    @Test func indexMapsColorsToPaletteIndices() {
        let indexed = PaletteCycle.index(image(), palette: palette)
        #expect(indexed.indices == [0, 1, 2])
    }

    @Test func offsetZeroIsIdentity() {
        let indexed = PaletteCycle.index(image(), palette: palette)
        #expect(PaletteCycle.recolor(indexed, offset: 0) == image())
    }

    @Test func fullRotationIsIdentity() {
        let indexed = PaletteCycle.index(image(), palette: palette)
        #expect(PaletteCycle.recolor(indexed, offset: palette.colors.count) == image())
    }

    @Test func offsetOneShiftsEachIndexByOne() {
        let indexed = PaletteCycle.index(image(), palette: palette)
        let out = PaletteCycle.recolor(indexed, offset: 1)
        #expect(out.pixels[0] == RGBColor(r: 20, g: 0, b: 0))  // idx 0 -> color 1
        #expect(out.pixels[1] == RGBColor(r: 30, g: 0, b: 0))  // idx 1 -> color 2
        #expect(out.pixels[2] == RGBColor(r: 10, g: 0, b: 0))  // idx 2 -> color 0 (wrap)
    }

    @Test func negativeOffsetWrapsCorrectly() {
        let indexed = PaletteCycle.index(image(), palette: palette)
        let out = PaletteCycle.recolor(indexed, offset: -1)
        #expect(out.pixels[0] == RGBColor(r: 30, g: 0, b: 0))  // idx 0 -> color 2 (wrap)
    }
}
