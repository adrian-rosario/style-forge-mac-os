import Testing

@testable import StyleForgeKit

@Suite struct FrameLayoutTests {

    typealias Rect = FrameLayout.Rect

    @Test func rectsForAKnownCanvas() {
        // 640 canvas, 28 inset, 56 border → outer 584, interior 472.
        let f = FrameLayout(canvasW: 640, canvasH: 640, border: 56, inset: 28)
        #expect(f.border == 56)
        #expect(f.inset == 28)
        #expect(f.outer == Rect(x: 28, y: 28, width: 584, height: 584))
        #expect(f.interior == Rect(x: 84, y: 84, width: 472, height: 472))
        #expect(f.top == Rect(x: 84, y: 28, width: 472, height: 56))
        #expect(f.bottom == Rect(x: 84, y: 556, width: 472, height: 56))
        #expect(f.left == Rect(x: 28, y: 84, width: 56, height: 472))
        #expect(f.right == Rect(x: 556, y: 84, width: 56, height: 472))
        #expect(f.topLeft == Rect(x: 28, y: 28, width: 56, height: 56))
        #expect(f.topRight == Rect(x: 556, y: 28, width: 56, height: 56))
        #expect(f.bottomLeft == Rect(x: 28, y: 556, width: 56, height: 56))
        #expect(f.bottomRight == Rect(x: 556, y: 556, width: 56, height: 56))
    }

    @Test func nonSquareCanvasWithNoInset() {
        let f = FrameLayout(canvasW: 512, canvasH: 384, border: 40, inset: 0)
        #expect(f.outer == Rect(x: 0, y: 0, width: 512, height: 384))
        #expect(f.interior == Rect(x: 40, y: 40, width: 432, height: 304))
        #expect(f.top.width == 432)
        #expect(f.left.height == 304)
        #expect(f.bottomRight == Rect(x: 472, y: 344, width: 40, height: 40))
    }

    /// The nine cells tile the outer rect exactly: none empty, none overlapping, all inside,
    /// and their areas add up to the outer rect's.
    @Test func cellsPartitionTheOuterRect() {
        // (canvasW, canvasH, border, inset) — sane, non-square, odd, oversized, and tiny cases.
        let cases = [
            (640, 640, 56, 28), (512, 384, 40, 0), (257, 131, 17, 9), (300, 300, 500, 500),
            (64, 64, 0, 0), (3, 3, 10, 10),
        ]
        for c in cases {
            let f = FrameLayout(canvasW: c.0, canvasH: c.1, border: c.2, inset: c.3)
            let cells = f.cells
            #expect(cells.count == 9)
            for cell in cells {
                #expect(!cell.isEmpty)
                #expect(f.outer.contains(cell))
            }
            for i in cells.indices {
                for j in cells.indices where j > i {
                    #expect(!cells[i].intersects(cells[j]), "cells \(i) and \(j) overlap for \(c)")
                }
            }
            #expect(cells.reduce(0) { $0 + $1.area } == f.outer.area)
            #expect(Rect(x: 0, y: 0, width: f.canvasW, height: f.canvasH).contains(f.outer))
        }
    }

    @Test func edgesAndCornersAreOrderedClockwise() {
        let f = FrameLayout(canvasW: 200, canvasH: 200, border: 20, inset: 10)
        #expect(f.edges == [f.top, f.right, f.bottom, f.left])
        #expect(f.corners == [f.topLeft, f.topRight, f.bottomRight, f.bottomLeft])
        // Each edge strip butts flush against the corner on either end.
        #expect(f.topLeft.maxX == f.top.x)
        #expect(f.top.maxX == f.topRight.x)
        #expect(f.topRight.maxY == f.right.y)
        #expect(f.right.maxY == f.bottomRight.y)
        #expect(f.left.maxX == f.interior.x)
        #expect(f.interior.maxY == f.bottom.y)
    }

    @Test func oversizedBorderAndInsetAreClampedSoTheInteriorSurvives() {
        let f = FrameLayout(canvasW: 300, canvasH: 300, border: 500, inset: 500)
        #expect(f.inset == 148)
        #expect(f.border == 1)
        #expect(f.interior.width >= 1)
        #expect(f.interior.height >= 1)

        let wide = FrameLayout(canvasW: 300, canvasH: 300, border: 500, inset: 0)
        #expect(wide.border == 149)
        #expect(wide.interior == Rect(x: 149, y: 149, width: 2, height: 2))

        let negative = FrameLayout(canvasW: 100, canvasH: 100, border: -5, inset: -5)
        #expect(negative.inset == 0)
        #expect(negative.border == 1)
    }

    @Test func fieldRectPullsInByTheGutter() {
        let f = FrameLayout(canvasW: 640, canvasH: 640, border: 56, inset: 28)
        #expect(f.fieldRect(gutter: 0) == f.interior)
        #expect(f.fieldRect(gutter: 7) == Rect(x: 91, y: 91, width: 458, height: 458))
        #expect(f.interior.contains(f.fieldRect(gutter: 7)))
        // An absurd gutter still leaves a drawable field.
        #expect(!f.fieldRect(gutter: 10_000).isEmpty)
    }

    @Test func bandPaddingLeavesABand() {
        #expect(FrameLayout.bandPadding(border: 56, rule: 2) == 9)  // 2 rule + 7 air
        #expect(FrameLayout.bandPadding(border: 16, rule: 2) == 4)  // 2 rule + min 2 air
        for border in 1...128 {
            for rule in 0...4 {
                let pad = FrameLayout.bandPadding(border: border, rule: rule)
                #expect(pad >= 0)
                #expect(border - 2 * pad >= 1)
            }
        }
        #expect(FrameLayout.defaultGutter(border: 56) == 7)
        #expect(FrameLayout.defaultGutter(border: 4) == 2)
    }

    @Test func fittedPeriodSpansTheEdgeWithWholeRepeats() {
        let exact = FrameLayout.fittedPeriod(edgeLength: 480, desired: 48)
        #expect(exact.count == 10)
        #expect(exact.period == 48)

        let snapped = FrameLayout.fittedPeriod(edgeLength: 472, desired: 48)
        #expect(snapped.count == 10)
        #expect(snapped.period == 47)

        // Desired period longer than the edge → one repeat, the edge's length.
        let single = FrameLayout.fittedPeriod(edgeLength: 100, desired: 300)
        #expect(single.count == 1)
        #expect(single.period == 100)

        for edge in [1, 7, 100, 333, 472, 1000] {
            for desired in [0, 1, 16, 48, 128] {
                let fit = FrameLayout.fittedPeriod(edgeLength: edge, desired: desired)
                #expect(fit.count >= 1)
                #expect(fit.period >= 1)
                #expect(fit.count * fit.period <= edge)
                #expect(edge - fit.count * fit.period < fit.count)  // < 1 px stretch per repeat
            }
        }
    }

    @Test func gridCellsTileTheRectExactly() {
        let rect = Rect(x: 10, y: 20, width: 100, height: 70)
        let cells = FrameLayout.gridCells(in: rect, cols: 3, rows: 2)
        #expect(cells.count == 6)
        #expect(cells.first == Rect(x: 10, y: 20, width: 33, height: 35))
        #expect(cells.last?.maxX == rect.maxX)
        #expect(cells.last?.maxY == rect.maxY)
        #expect(cells.reduce(0) { $0 + $1.area } == rect.area)
        for i in cells.indices {
            #expect(rect.contains(cells[i]))
            for j in cells.indices where j > i {
                #expect(!cells[i].intersects(cells[j]))
            }
        }
        // 1×1 is the rect itself; nonsense counts fall back to 1.
        #expect(FrameLayout.gridCells(in: rect, cols: 1, rows: 1) == [rect])
        #expect(FrameLayout.gridCells(in: rect, cols: 0, rows: -3) == [rect])
    }
}
