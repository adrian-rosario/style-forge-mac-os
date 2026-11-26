import Testing

@testable import StyleForgeKit

@Suite struct ZoomMathTests {
    @Test func clampsBelowMinToOne() {
        #expect(ZoomMath.clampScale(0.3) == 1.0)
    }

    @Test func clampsAboveMaxTo32() {
        #expect(ZoomMath.clampScale(100) == 32.0)
    }

    @Test func passesThroughInRange() {
        #expect(ZoomMath.clampScale(4.5) == 4.5)
    }
}
