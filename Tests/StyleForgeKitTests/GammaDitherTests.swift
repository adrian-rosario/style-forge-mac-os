import Testing

@testable import StyleForgeKit

@Suite struct GammaDitherTests {

    @Test func sRGBLinearRoundTripsWithinOne() {
        for v in 0...255 {
            let back = Gamma.toByte(Gamma.toLinear(UInt8(v)))
            #expect(abs(Int(back) - v) <= 1)
        }
    }

    private let bw = Palette(
        id: "bw", name: "BW",
        colors: [RGBColor(r: 0, g: 0, b: 0), RGBColor(r: 255, g: 255, b: 255)])

    private func midGray() -> PixelBuffer {
        PixelBuffer(width: 1, height: 1, pixels: [RGBColor(r: 128, g: 128, b: 128)])
    }

    @Test func gammaChangesTheMidGrayDecision() {
        let sRGB = Ditherer.apply(midGray(), palette: bw, mode: .none, strength: 1, gammaCorrect: false)
        let linear = Ditherer.apply(midGray(), palette: bw, mode: .none, strength: 1, gammaCorrect: true)
        #expect(sRGB.pixels[0] == RGBColor(r: 255, g: 255, b: 255))  // sRGB rounds up to white
        #expect(linear.pixels[0] == RGBColor(r: 0, g: 0, b: 0))  // linear lands on black
    }

    @Test func gammaOutputIsPaletteOnlyAndDeterministic() {
        var pixels: [RGBColor] = []
        for i in 0..<64 { pixels.append(RGBColor(r: UInt8(i * 4), g: 128, b: UInt8(255 - i * 4))) }
        let img = PixelBuffer(width: 8, height: 8, pixels: pixels)
        let palette = FixedPalettes.gameBoy

        let a = Ditherer.apply(img, palette: palette, mode: .floydSteinberg, strength: 1, gammaCorrect: true)
        let b = Ditherer.apply(img, palette: palette, mode: .floydSteinberg, strength: 1, gammaCorrect: true)
        #expect(a.pixels == b.pixels)  // deterministic
        #expect(a.pixels.allSatisfy { palette.colors.contains($0) })  // palette-only
    }
}
