import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct ScalerTests {
    @Test func downscaleAveragesTheBlock() {
        let image = PixelBuffer(
            width: 2, height: 2,
            pixels: [
                RGBColor(r: 0, g: 0, b: 0), RGBColor(r: 40, g: 40, b: 40),
                RGBColor(r: 80, g: 80, b: 80), RGBColor(r: 120, g: 120, b: 120),
            ])
        let out = Downscaler.downscale(image, factor: 2)
        #expect(out.width == 1 && out.height == 1)
        #expect(out[0, 0] == RGBColor(r: 60, g: 60, b: 60))  // mean of 0,40,80,120
    }

    @Test func downscaleFactorOneIsIdentity() {
        let image = PixelBuffer(width: 1, height: 1, pixels: [RGBColor(r: 7, g: 8, b: 9)])
        #expect(Downscaler.downscale(image, factor: 1) == image)
    }

    @Test func upscaleReplicatesEachPixel() {
        let image = PixelBuffer(width: 1, height: 1, pixels: [RGBColor(r: 5, g: 6, b: 7)])
        let out = NearestNeighborScaler.upscale(image, factor: 2)
        #expect(out.width == 2 && out.height == 2)
        #expect(out.pixels.allSatisfy { $0 == RGBColor(r: 5, g: 6, b: 7) })
    }

    @Test func upscaleFactorOneIsIdentity() {
        let image = PixelBuffer(
            width: 2, height: 1, pixels: [RGBColor(r: 1, g: 1, b: 1), RGBColor(r: 2, g: 2, b: 2)])
        #expect(NearestNeighborScaler.upscale(image, factor: 1) == image)
    }
}
