import Foundation
import Testing

@testable import StyleForgeKit

@Suite struct BayerMatrixTests {
    @Test func order1IsSingleZero() {
        #expect(BayerMatrix.matrix(order: 1) == [[0]])
    }

    @Test func order2IsClassicPattern() {
        #expect(BayerMatrix.matrix(order: 2) == [[0, 2], [3, 1]])
    }

    @Test func order4IsAPermutationOf0To15() {
        let flat = BayerMatrix.matrix(order: 4).flatMap { $0 }
        #expect(flat.count == 16)
        #expect(Set(flat) == Set(0..<16))
    }

    @Test func thresholdsAreNormalized() {
        let thresholds = BayerMatrix.thresholds(order: 2)
        #expect(thresholds.count == 2 && thresholds[0].count == 2)
        #expect(thresholds.flatMap { $0 }.allSatisfy { $0 > 0 && $0 < 1 })
    }
}
