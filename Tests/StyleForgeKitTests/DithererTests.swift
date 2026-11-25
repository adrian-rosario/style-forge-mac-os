import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct DithererTests {
    private let blackWhite = Palette(
        id: "bw", name: "BW",
        colors: [RGBColor(r: 0, g: 0, b: 0), RGBColor(r: 255, g: 255, b: 255)])

    private func gradient(_ w: Int, _ h: Int) -> PixelBuffer {
        var pixels: [RGBColor] = []
        for y in 0..<h {
            for x in 0..<w {
                pixels.append(RGBColor(r: UInt8(x * 32 % 256), g: UInt8(y * 32 % 256), b: 128))
            }
        }
        return PixelBuffer(width: w, height: h, pixels: pixels)
    }

    @Test func everyModeOutputsOnlyPaletteColors() {
        let image = gradient(8, 8)
        let palette = FixedPalettes.gameBoy
        for mode in DitherMode.allCases {
            let out = Ditherer.apply(image, palette: palette, mode: mode, strength: 1.0)
            #expect(out.pixels.allSatisfy { palette.colors.contains($0) })
        }
    }

    @Test func solidImageSnapsUniformly() {
        let image = PixelBuffer(
            width: 4, height: 4, pixels: Array(repeating: RGBColor(r: 20, g: 20, b: 20), count: 16))
        let out = Ditherer.apply(image, palette: blackWhite, mode: .none, strength: 1)
        #expect(out.pixels.allSatisfy { $0 == RGBColor(r: 0, g: 0, b: 0) })  // 20 is nearer black
    }

    @Test func midGrayErrorDiffusesToBothColors() {
        let image = PixelBuffer(
            width: 8, height: 8, pixels: Array(repeating: RGBColor(r: 128, g: 128, b: 128), count: 64))
        let out = Ditherer.apply(image, palette: blackWhite, mode: .floydSteinberg, strength: 1)
        #expect(out.pixels.contains(RGBColor(r: 0, g: 0, b: 0)))
        #expect(out.pixels.contains(RGBColor(r: 255, g: 255, b: 255)))
    }
}
