import CoreGraphics
import Foundation
import StyleForgeKit

/// Composites a framed panel (COMP-B): an interior field, a frieze strip along each of the four
/// edges, and a corner motif at each corner — so a pattern reads as a designed object rather
/// than an edge-to-edge texture. Pure CoreGraphics; where everything goes is `FrameLayout`.
///
/// Orientation convention: `strip` is the TOP edge as generated — its top row faces OUT of the
/// frame — and `corner` is the TOP-LEFT corner. The other edges/corners are the same image
/// rotated in clockwise quarter-turns, so the band runs clockwise around the panel.
///
/// Mirrors `compose_frame` in pattern-forge-motif-lab/proto_frame_compose.py.
enum FrameComposer {

    /// - Parameters:
    ///   - field: the interior pattern. Drawn into each cell of a `fieldCols × fieldRows` grid
    ///     over the field rect — 1×1 for a continuous field rendered at that size, n×n to lay
    ///     whole units of a bounded motif without cutting them at the frame.
    ///   - strip: one or more whole frieze periods; stretched to each edge's length.
    ///   - corner: a square motif; scaled to the band thickness.
    ///   - border: thickness of the border ring. `inset`: paper margin outside it.
    ///   - rule: thickness of the ink rule lines either side of the ring (0 = none).
    ///   - gutter: paper gap between the inner rule and the field (nil = the layout default).
    static func render(
        field: CGImage, strip: CGImage, corner: CGImage,
        canvasW: Int, canvasH: Int, border: Int, inset: Int,
        fg: RGBColor, bg: RGBColor,
        rule: Int = 2, gutter: Int? = nil, fieldCols: Int = 1, fieldRows: Int = 1
    ) -> CGImage? {
        guard canvasW >= 3, canvasH >= 3 else { return nil }
        let layout = FrameLayout(canvasW: canvasW, canvasH: canvasH, border: border, inset: inset)
        let ringRule = max(0, min(rule, layout.border / 4))
        let pad = FrameLayout.bandPadding(border: layout.border, rule: ringRule)
        let fieldRect = layout.fieldRect(
            gutter: gutter ?? FrameLayout.defaultGutter(border: layout.border))

        let space = CGColorSpaceCreateDeviceRGB()
        guard
            let ctx = CGContext(
                data: nil, width: canvasW, height: canvasH, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        // The context stays in CoreGraphics' native bottom-left space (so images draw upright);
        // `cgRect` converts each top-left layout rect on the way in.
        ctx.setShouldAntialias(false)
        ctx.interpolationQuality = .none
        let flip = { (r: FrameLayout.Rect) in cgRect(r, canvasH: canvasH) }

        setFill(ctx, bg)
        ctx.fill(CGRect(x: 0, y: 0, width: canvasW, height: canvasH))

        // 1. Interior field.
        for cell in FrameLayout.gridCells(in: fieldRect, cols: fieldCols, rows: fieldRows) {
            ctx.draw(field, in: flip(cell))
        }

        // 2. Edges: the band sits inside the ring with `pad` of paper either side.
        for (turns, edge) in layout.edges.enumerated() {
            let horizontal = turns % 2 == 0
            let band =
                horizontal
                ? FrameLayout.Rect(
                    x: edge.x, y: edge.y + pad, width: edge.width, height: edge.height - 2 * pad)
                : FrameLayout.Rect(
                    x: edge.x + pad, y: edge.y, width: edge.width - 2 * pad, height: edge.height)
            draw(strip, in: flip(band), quarterTurnsClockwise: turns, ctx: ctx)
        }

        // 3. Corners: scaled down from the generator's size, so smooth this one draw.
        ctx.interpolationQuality = .high
        for (turns, cornerRect) in layout.corners.enumerated() {
            draw(corner, in: flip(cornerRect.insetBy(pad)), quarterTurnsClockwise: turns, ctx: ctx)
        }
        ctx.interpolationQuality = .none

        // 4. Rules: outer edge of the ring, inner edge of the ring (drawn inside the ring, so
        //    the field keeps its rect), and a box around each corner square.
        if ringRule > 0 {
            setFill(ctx, fg)
            strokeInside(layout.outer, thickness: ringRule, ctx: ctx, canvasH: canvasH)
            let i = layout.interior
            let innerRule = FrameLayout.Rect(
                x: i.x - ringRule, y: i.y - ringRule,
                width: i.width + 2 * ringRule, height: i.height + 2 * ringRule)
            strokeInside(innerRule, thickness: ringRule, ctx: ctx, canvasH: canvasH)
            for cornerRect in layout.corners {
                strokeInside(cornerRect, thickness: ringRule, ctx: ctx, canvasH: canvasH)
            }
        }
        return ctx.makeImage()
    }

    // MARK: - Drawing helpers

    /// A top-left-origin layout rect in the context's bottom-left-origin space.
    static func cgRect(_ r: FrameLayout.Rect, canvasH: Int) -> CGRect {
        CGRect(x: r.x, y: canvasH - r.y - r.height, width: r.width, height: r.height)
    }

    /// Draw `image` filling `rect`, rotated clockwise (as seen) by `turns` quarter-turns. The
    /// rotation matrices are exact (0/±1), so no trig error bleeds across pixel edges.
    private static func draw(
        _ image: CGImage, in rect: CGRect, quarterTurnsClockwise turns: Int, ctx: CGContext
    ) {
        guard rect.width > 0, rect.height > 0 else { return }
        let k = ((turns % 4) + 4) % 4
        if k == 0 {
            ctx.draw(image, in: rect)
            return
        }
        // y-up space: a clockwise quarter-turn is a rotation by −90°.
        let rotation: CGAffineTransform =
            switch k {
            case 1: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: 0)
            case 2: CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: 0, ty: 0)
            default: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 0, ty: 0)
            }
        // Odd turns swap the axes: the un-rotated image is as long as the rect is tall.
        let w = k % 2 == 0 ? rect.width : rect.height
        let h = k % 2 == 0 ? rect.height : rect.width
        ctx.saveGState()
        ctx.translateBy(x: rect.midX, y: rect.midY)
        ctx.concatenate(rotation)
        ctx.draw(image, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        ctx.restoreGState()
    }

    /// Fill a `thickness`-px line just inside each side of `r` with the current fill color.
    private static func strokeInside(
        _ r: FrameLayout.Rect, thickness: Int, ctx: CGContext, canvasH: Int
    ) {
        let t = min(thickness, r.width / 2, r.height / 2)
        guard t > 0 else { return }
        let sides = [
            FrameLayout.Rect(x: r.x, y: r.y, width: r.width, height: t),  // top
            FrameLayout.Rect(x: r.x, y: r.maxY - t, width: r.width, height: t),  // bottom
            FrameLayout.Rect(x: r.x, y: r.y, width: t, height: r.height),  // left
            FrameLayout.Rect(x: r.maxX - t, y: r.y, width: t, height: r.height),  // right
        ]
        for side in sides { ctx.fill(cgRect(side, canvasH: canvasH)) }
    }

    private static func setFill(_ ctx: CGContext, _ c: RGBColor) {
        ctx.setFillColor(
            red: CGFloat(c.r) / 255, green: CGFloat(c.g) / 255, blue: CGFloat(c.b) / 255, alpha: 1)
    }
}
