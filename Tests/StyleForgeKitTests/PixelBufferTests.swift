import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct PixelBufferTests {
    @Test func subscriptReadsAndWrites() {
        var buffer = PixelBuffer(
            width: 2, height: 2,
            pixels: [
                RGBColor(r: 1, g: 1, b: 1), RGBColor(r: 2, g: 2, b: 2),
                RGBColor(r: 3, g: 3, b: 3), RGBColor(r: 4, g: 4, b: 4),
            ])
        #expect(buffer[0, 0] == RGBColor(r: 1, g: 1, b: 1))
        #expect(buffer[1, 1] == RGBColor(r: 4, g: 4, b: 4))

        buffer[1, 0] = RGBColor(r: 9, g: 9, b: 9)
        #expect(buffer[1, 0] == RGBColor(r: 9, g: 9, b: 9))
    }
}
