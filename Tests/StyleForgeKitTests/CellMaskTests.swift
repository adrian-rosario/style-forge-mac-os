import Testing

@testable import StyleForgeKit

@Suite struct CellMaskTests {

    private let w = 16
    private let h = 16

    @Test func nonShapedTypesAreFullyCovered() {
        let m = CellMask.mask(.straight, width: w, height: h)
        #expect(m.count == w * h)
        #expect(m.allSatisfy { $0 == 1.0 })
    }

    @Test func masksAreBinaryCoverage() {
        for type in [RepeatType.ogee, .scallop] {
            let m = CellMask.mask(type, width: w, height: h)
            #expect(m.allSatisfy { $0 == 0.0 || $0 == 1.0 })
            #expect(m.contains(0.0) && m.contains(1.0), "\(type) must be a real shape")
        }
    }

    @Test func scallopIsHorizontallySymmetric() {
        let m = CellMask.mask(.scallop, width: w, height: h)
        for y in 0..<h {
            for x in 0..<w {
                #expect(m[y * w + x] == m[y * w + (w - 1 - x)])
            }
        }
    }

    @Test func ogeeIsSymmetricAndPinchedAtTop() {
        let m = CellMask.mask(.ogee, width: w, height: h)
        for y in 0..<h {
            for x in 0..<w {
                #expect(m[y * w + x] == m[y * w + (w - 1 - x)], "horizontal symmetry")
                #expect(m[y * w + x] == m[(h - 1 - y) * w + x], "vertical symmetry")
            }
        }
        let topRow = (0..<w).reduce(0.0) { $0 + m[$1] }
        let midRow = (0..<w).reduce(0.0) { $0 + m[(h / 2) * w + $1] }
        #expect(topRow < midRow, "ogee is pinched at the top, wide in the middle")
    }
}
