import CoreGraphics
import Foundation
import StyleForgeKit

/// Composites a tile across a canvas in a chosen repeat system. The center cell is
/// drawn solid and the neighbors at `ghostOpacity`, so a designer can see what
/// lands in the overlap zones. Shaped repeats (ogee/scallop) clip the tile to a
/// `CellMask` first so the cells interlock.
enum RepeatComposer {

    static func render(
        tile: CGImage, type: RepeatType, canvasW: Int, canvasH: Int,
        ghostOpacity: CGFloat, highlightCenter: Bool
    ) -> CGImage? {
        let w = tile.width, h = tile.height
        guard w > 0, h > 0, canvasW > 0, canvasH > 0 else { return nil }

        let space = CGColorSpaceCreateDeviceRGB()
        guard
            let ctx = CGContext(
                data: nil, width: canvasW, height: canvasH, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }

        ctx.interpolationQuality = .none
        // Top-left origin, images upright.
        ctx.translateBy(x: 0, y: CGFloat(canvasH))
        ctx.scaleBy(x: 1, y: -1)

        ctx.setFillColor(gray: 0.1, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: canvasW, height: canvasH))

        let drawable = type.isShaped ? (masked(tile, type: type) ?? tile) : tile
        let placements = RepeatLayout.placements(
            type, tileW: w, tileH: h, canvasW: canvasW, canvasH: canvasH)
        let center = RepeatLayout.centerPlacement(
            placements, tileW: w, tileH: h, canvasW: canvasW, canvasH: canvasH)

        for p in placements {
            let rect = CGRect(x: p.x, y: p.y, width: w, height: h)
            ctx.setAlpha(p == center ? 1.0 : ghostOpacity)
            ctx.draw(drawable, in: rect)
        }
        ctx.setAlpha(1.0)

        if highlightCenter, let c = center {
            ctx.setStrokeColor(red: 0.35, green: 0.2, blue: 0.6, alpha: 1)
            ctx.setLineWidth(2)
            ctx.stroke(CGRect(x: c.x, y: c.y, width: w, height: h))
        }
        return ctx.makeImage()
    }

    /// Clip the tile's alpha to a shaped cell mask.
    private static func masked(_ tile: CGImage, type: RepeatType) -> CGImage? {
        let w = tile.width, h = tile.height
        let space = CGColorSpaceCreateDeviceRGB()
        guard
            let ctx = CGContext(
                data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let maskImage = maskImage(type: type, w: w, h: h)
        else { return nil }
        ctx.interpolationQuality = .none
        ctx.draw(tile, in: CGRect(x: 0, y: 0, width: w, height: h))
        ctx.setBlendMode(.destinationIn)
        ctx.draw(maskImage, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage()
    }

    /// A white image whose alpha is the cell mask (premultiplied → rgb = alpha).
    private static func maskImage(type: RepeatType, w: Int, h: Int) -> CGImage? {
        let mask = CellMask.mask(type, width: w, height: h)
        guard mask.count == w * h else { return nil }
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        for i in 0..<(w * h) {
            let a = UInt8(max(0, min(255, Int((mask[i] * 255).rounded()))))
            let o = i * 4
            bytes[o] = a
            bytes[o + 1] = a
            bytes[o + 2] = a
            bytes[o + 3] = a
        }
        let space = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(
            width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
            space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}
