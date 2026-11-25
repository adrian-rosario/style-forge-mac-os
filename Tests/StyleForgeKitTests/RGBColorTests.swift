import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct RGBColorTests {
    @Test func distanceBlackToWhiteIsMax() {
        let black = RGBColor(r: 0, g: 0, b: 0)
        let white = RGBColor(r: 255, g: 255, b: 255)
        #expect(black.squaredDistance(to: white) == 195_075)
        #expect(black.squaredDistance(to: black) == 0)
    }

    @Test func hexRoundTrips() throws {
        let color = try #require(RGBColor(hex: "#FF8800"))
        #expect(color == RGBColor(r: 255, g: 136, b: 0))
        #expect(color.hex == "#FF8800")
        #expect(RGBColor(hex: "00FF00") == RGBColor(r: 0, g: 255, b: 0))  // no leading '#'
    }

    @Test func malformedHexIsNil() {
        #expect(RGBColor(hex: "12345") == nil)
        #expect(RGBColor(hex: "ZZZZZZ") == nil)
    }
}
