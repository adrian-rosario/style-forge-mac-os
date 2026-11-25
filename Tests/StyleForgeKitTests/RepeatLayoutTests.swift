import Testing

@testable import StyleForgeKit

@Suite struct RepeatLayoutTests {

    private func has(_ ps: [RepeatLayout.Placement], _ x: Int, _ y: Int) -> Bool {
        ps.contains(RepeatLayout.Placement(x: x, y: y))
    }

    private func cornersCovered(_ ps: [RepeatLayout.Placement], w: Int, h: Int, cw: Int, ch: Int) -> Bool {
        let corners = [(0, 0), (cw - 1, ch - 1), (cw - 1, 0), (0, ch - 1)]
        return corners.allSatisfy { px, py in
            ps.contains { $0.x <= px && px < $0.x + w && $0.y <= py && py < $0.y + h }
        }
    }

    @Test func straightIsAGrid() {
        let ps = RepeatLayout.placements(.straight, tileW: 10, tileH: 10, canvasW: 30, canvasH: 30)
        #expect(has(ps, 0, 0))
        #expect(has(ps, 10, 10))
    }

    @Test func halfDropOffsetsOddColumns() {
        let ps = RepeatLayout.placements(.halfDrop, tileW: 10, tileH: 10, canvasW: 30, canvasH: 30)
        #expect(has(ps, 10, 5))  // odd column dropped half
        #expect(has(ps, 20, 0))  // even column flush
    }

    @Test func halfBrickOffsetsOddRows() {
        let ps = RepeatLayout.placements(.halfBrick, tileW: 10, tileH: 10, canvasW: 30, canvasH: 30)
        #expect(has(ps, 5, 10))  // odd row shifted half
        #expect(has(ps, 0, 20))  // even row flush
    }

    @Test func diamondInterleavesTwoGrids() {
        let ps = RepeatLayout.placements(.diamond, tileW: 10, tileH: 10, canvasW: 30, canvasH: 30)
        #expect(has(ps, 0, 0))
        #expect(has(ps, 5, 5))  // the interleaved half-cell grid
    }

    @Test func everyLatticeCoversTheCanvasCorners() {
        for type in [RepeatType.straight, .halfDrop, .halfBrick, .diamond] {
            let ps = RepeatLayout.placements(type, tileW: 10, tileH: 10, canvasW: 30, canvasH: 30)
            #expect(cornersCovered(ps, w: 10, h: 10, cw: 30, ch: 30), "\(type) must cover corners")
        }
    }

    @Test func centerPlacementIsNearestTheMiddle() {
        let ps = RepeatLayout.placements(.straight, tileW: 10, tileH: 10, canvasW: 30, canvasH: 30)
        let center = RepeatLayout.centerPlacement(ps, tileW: 10, tileH: 10, canvasW: 30, canvasH: 30)
        #expect(center == RepeatLayout.Placement(x: 10, y: 10))
    }
}
