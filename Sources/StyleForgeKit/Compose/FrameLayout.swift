import Foundation

/// Where the pieces of a framed composition go (COMP-B): a border ring `border` px thick,
/// `inset` px in from the canvas edge, made of four corner squares and four edge strips, around
/// the interior it encloses. Pure integer rect math — no drawing — so it's fully unit-testable.
///
/// Coordinates are top-left origin (x right, y down), like `RepeatLayout`. The nine cells
/// (interior + 4 edges + 4 corners) partition `outer` exactly: no gaps, no overlaps.
///
/// Mirrors `frame_layout` in pattern-forge-motif-lab/proto_frame_compose.py.
public struct FrameLayout: Sendable, Equatable {

    /// An integer pixel rect, top-left origin.
    public struct Rect: Sendable, Equatable {
        public let x: Int
        public let y: Int
        public let width: Int
        public let height: Int

        public init(x: Int, y: Int, width: Int, height: Int) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }

        public var maxX: Int { x + width }
        public var maxY: Int { y + height }
        public var area: Int { max(0, width) * max(0, height) }
        public var isEmpty: Bool { width <= 0 || height <= 0 }

        /// True when the two rects share at least one pixel (touching edges don't count).
        public func intersects(_ other: Rect) -> Bool {
            !isEmpty && !other.isEmpty
                && x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY
        }

        /// True when `other` lies entirely inside this rect.
        public func contains(_ other: Rect) -> Bool {
            other.x >= x && other.y >= y && other.maxX <= maxX && other.maxY <= maxY
        }

        /// Shrink by `amount` on every side, clamped so at least 1 px survives.
        public func insetBy(_ amount: Int) -> Rect {
            let a = max(0, min(amount, (min(width, height) - 1) / 2))
            return Rect(x: x + a, y: y + a, width: width - 2 * a, height: height - 2 * a)
        }
    }

    public let canvasW: Int
    public let canvasH: Int
    /// The border ring's thickness after clamping.
    public let border: Int
    /// The paper margin outside the ring after clamping.
    public let inset: Int

    /// The whole framed object: the ring plus what it encloses.
    public let outer: Rect
    /// The hole in the ring — where the field goes.
    public let interior: Rect
    public let top: Rect
    public let bottom: Rect
    public let left: Rect
    public let right: Rect
    public let topLeft: Rect
    public let topRight: Rect
    public let bottomLeft: Rect
    public let bottomRight: Rect

    /// `border` and `inset` are clamped so the interior never collapses: whatever is asked for,
    /// every cell keeps at least 1 px. The canvas itself is floored at 3 px a side.
    public init(canvasW: Int, canvasH: Int, border: Int, inset: Int) {
        let w = max(3, canvasW)
        let h = max(3, canvasH)
        let short = min(w, h)
        let m = max(0, min(inset, (short - 3) / 2))
        let b = max(1, min(border, (short - 2 * m - 1) / 2))

        let outerW = w - 2 * m
        let outerH = h - 2 * m
        let innerW = outerW - 2 * b
        let innerH = outerH - 2 * b
        let x0 = m
        let y0 = m
        let x1 = x0 + b  // interior origin
        let y1 = y0 + b
        let x2 = x1 + innerW  // far edge / corner origins
        let y2 = y1 + innerH

        self.canvasW = w
        self.canvasH = h
        self.border = b
        self.inset = m
        outer = Rect(x: x0, y: y0, width: outerW, height: outerH)
        interior = Rect(x: x1, y: y1, width: innerW, height: innerH)
        top = Rect(x: x1, y: y0, width: innerW, height: b)
        bottom = Rect(x: x1, y: y2, width: innerW, height: b)
        left = Rect(x: x0, y: y1, width: b, height: innerH)
        right = Rect(x: x2, y: y1, width: b, height: innerH)
        topLeft = Rect(x: x0, y: y0, width: b, height: b)
        topRight = Rect(x: x2, y: y0, width: b, height: b)
        bottomLeft = Rect(x: x0, y: y2, width: b, height: b)
        bottomRight = Rect(x: x2, y: y2, width: b, height: b)
    }

    /// The four edge strips, clockwise from the top: top, right, bottom, left. The index is the
    /// number of clockwise quarter-turns that carries the top strip onto that edge.
    public var edges: [Rect] { [top, right, bottom, left] }

    /// The four corner squares, clockwise from top-left: TL, TR, BR, BL. The index is the number
    /// of clockwise quarter-turns that carries the top-left corner motif onto that corner.
    public var corners: [Rect] { [topLeft, topRight, bottomRight, bottomLeft] }

    /// All nine cells: the interior, then the edges, then the corners.
    public var cells: [Rect] { [interior] + edges + corners }

    /// Where the field is drawn: the interior pulled in by `gutter` px of paper, so the pattern
    /// floats inside the inner rule instead of crashing into it.
    public func fieldRect(gutter: Int) -> Rect { interior.insetBy(gutter) }

    // MARK: - Fitting helpers

    /// Per-side paper inset between the ring's edge and the frieze band: the rule line plus some
    /// air. The band is `border - 2 * bandPadding` thick (always ≥ 1). Without this breathing room
    /// the band fuses with the field and the frame reads as noise.
    public static func bandPadding(border: Int, rule: Int) -> Int {
        let pad = max(0, rule) + max(2, border / 8)
        return max(0, min(pad, (border - 1) / 2))
    }

    /// The default paper gutter between the inner rule and the field.
    public static func defaultGutter(border: Int) -> Int { max(2, border / 8) }

    /// Snap a frieze period so a WHOLE number of repeats spans an edge — what keeps the corners
    /// tidy (no motif sliced where a strip meets a corner block). `count * period <= edgeLength`
    /// and the leftover is `< count` px, so stretching the strip to the edge costs under 1 px
    /// per repeat.
    public static func fittedPeriod(edgeLength: Int, desired: Int) -> (count: Int, period: Int) {
        let edge = max(1, edgeLength)
        let want = max(1, desired)
        let count = max(1, min(edge, (2 * edge + want) / (2 * want)))  // round half up
        return (count, max(1, edge / count))
    }

    /// Split `rect` into a `cols × rows` grid of cells (row-major) that tile it exactly — used to
    /// lay whole units of a bounded motif across the field instead of cutting them at the edge.
    public static func gridCells(in rect: Rect, cols: Int, rows: Int) -> [Rect] {
        let c = max(1, min(cols, max(1, rect.width)))
        let r = max(1, min(rows, max(1, rect.height)))
        var result: [Rect] = []
        result.reserveCapacity(c * r)
        for j in 0..<r {
            let y0 = rect.y + j * rect.height / r
            let y1 = rect.y + (j + 1) * rect.height / r
            for i in 0..<c {
                let x0 = rect.x + i * rect.width / c
                let x1 = rect.x + (i + 1) * rect.width / c
                result.append(Rect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))
            }
        }
        return result
    }
}
