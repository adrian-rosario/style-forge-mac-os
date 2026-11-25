import Foundation

/// Derives a palette from an image via **median-cut**: start with one box holding
/// every pixel, repeatedly split the box with the widest color range along that
/// channel at its median, until there are `colorCount` boxes, then average each.
public enum PaletteExtractor {
    public static func medianCut(_ pixels: [RGBColor], colorCount: Int) -> Palette {
        guard colorCount >= 1, !pixels.isEmpty else {
            return Palette(id: "extracted", name: "Extracted", colors: [])
        }

        var boxes: [[RGBColor]] = [pixels]
        while boxes.count < colorCount {
            guard let index = indexOfWidestSplittableBox(boxes) else { break }
            let (lower, upper) = split(boxes[index])
            boxes.remove(at: index)
            boxes.append(lower)
            boxes.append(upper)
        }
        return Palette(id: "extracted", name: "Extracted", colors: boxes.map(average))
    }

    // MARK: - Helpers

    /// (r, g, b) extents of a box.
    private static func ranges(_ box: [RGBColor]) -> (r: Int, g: Int, b: Int) {
        var rMin = 255, rMax = 0, gMin = 255, gMax = 0, bMin = 255, bMax = 0
        for c in box {
            rMin = min(rMin, Int(c.r)); rMax = max(rMax, Int(c.r))
            gMin = min(gMin, Int(c.g)); gMax = max(gMax, Int(c.g))
            bMin = min(bMin, Int(c.b)); bMax = max(bMax, Int(c.b))
        }
        return (rMax - rMin, gMax - gMin, bMax - bMin)
    }

    /// Index of the box (with more than one pixel) whose widest channel is largest.
    private static func indexOfWidestSplittableBox(_ boxes: [[RGBColor]]) -> Int? {
        var best: (index: Int, range: Int)?
        for (i, box) in boxes.enumerated() where box.count > 1 {
            let r = ranges(box)
            let widest = max(r.r, r.g, r.b)
            if best == nil || widest > best!.range { best = (i, widest) }
        }
        return best?.index
    }

    /// Split a box at the median of its widest channel.
    private static func split(_ box: [RGBColor]) -> ([RGBColor], [RGBColor]) {
        let r = ranges(box)
        let sorted: [RGBColor] =
            if r.r >= r.g && r.r >= r.b {
                box.sorted { $0.r < $1.r }
            } else if r.g >= r.b {
                box.sorted { $0.g < $1.g }
            } else {
                box.sorted { $0.b < $1.b }
            }
        let mid = sorted.count / 2
        return (Array(sorted[..<mid]), Array(sorted[mid...]))
    }

    /// Mean color of a box.
    private static func average(_ box: [RGBColor]) -> RGBColor {
        guard !box.isEmpty else { return RGBColor(r: 0, g: 0, b: 0) }
        var rs = 0, gs = 0, bs = 0
        for c in box {
            rs += Int(c.r); gs += Int(c.g); bs += Int(c.b)
        }
        let n = box.count
        return RGBColor(r: UInt8(rs / n), g: UInt8(gs / n), b: UInt8(bs / n))
    }
}
