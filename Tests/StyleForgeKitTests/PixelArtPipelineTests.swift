import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct PixelArtPipelineTests {
    private func gradient(_ w: Int, _ h: Int) -> PixelBuffer {
        var pixels: [RGBColor] = []
        for y in 0..<h {
            for x in 0..<w {
                pixels.append(RGBColor(r: UInt8(x * 16 % 256), g: UInt8(y * 16 % 256), b: 90))
            }
        }
        return PixelBuffer(width: w, height: h, pixels: pixels)
    }

    @Test func outputIsDownscaledSizeTimesScale() {
        let image = PixelBuffer(
            width: 12, height: 9, pixels: Array(repeating: RGBColor(r: 100, g: 100, b: 100), count: 108))
        let settings = PixelArtSettings(
            pixelScale: 3, paletteMode: .fixed(FixedPalettes.gameBoy),
            ditherMode: .none, ditherStrength: 1)
        let out = PixelArtPipeline.render(image, settings: settings)
        // 12×9 downscaled by 3 → 4×3, upscaled by 3 → 12×9
        #expect(out.width == 12 && out.height == 9)
    }

    @Test func everyOutputPixelIsInTheResolvedPalette() {
        let settings = PixelArtSettings(
            pixelScale: 2, paletteMode: .fixed(FixedPalettes.pico8),
            ditherMode: .atkinson, ditherStrength: 1)
        let out = PixelArtPipeline.render(gradient(16, 16), settings: settings)
        #expect(out.pixels.allSatisfy { FixedPalettes.pico8.colors.contains($0) })
    }

    @Test func sameSettingsProduceIdenticalOutput() {
        let image = gradient(10, 10)
        let settings = PixelArtSettings(
            pixelScale: 2, paletteMode: .extract(colorCount: 8),
            ditherMode: .floydSteinberg, ditherStrength: 1)
        #expect(
            PixelArtPipeline.render(image, settings: settings)
                == PixelArtPipeline.render(image, settings: settings))
    }
}
