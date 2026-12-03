import CoreGraphics
import Foundation
import ImageIO
import StyleForgeKit
import UniformTypeIdentifiers

/// The platform glue between CoreGraphics images and the engine's `PixelBuffer`.
/// Keeping it in the app means `StyleForgeKit` stays pure and platform-free.
enum ImageBridge {
    /// Decode an image file into a `CGImage`, upright — EXIF orientation baked into the pixels so a
    /// portrait phone photo doesn't come in sideways. (Delegates to `OrientedImageLoader` in the kit.)
    static func loadCGImage(from url: URL) -> CGImage? {
        OrientedImageLoader.load(from: url)
    }

    /// Draw a `CGImage` into an RGBA8 buffer and lift out the RGB pixels.
    static func pixelBuffer(from image: CGImage) -> PixelBuffer? {
        let width = image.width, height = image.height
        guard width > 0, height > 0 else { return nil }

        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        guard
            let context = CGContext(
                data: &rgba, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }

        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        var pixels = [RGBColor]()
        pixels.reserveCapacity(width * height)
        for i in 0..<(width * height) {
            let o = i * 4
            pixels.append(RGBColor(r: rgba[o], g: rgba[o + 1], b: rgba[o + 2]))
        }
        return PixelBuffer(width: width, height: height, pixels: pixels)
    }

    /// Build an opaque `CGImage` from a `PixelBuffer` (no interpolation — crisp pixels).
    static func cgImage(from buffer: PixelBuffer) -> CGImage? {
        let width = buffer.width, height = buffer.height
        guard width > 0, height > 0 else { return nil }

        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        for i in 0..<(width * height) {
            let c = buffer.pixels[i]
            let o = i * 4
            rgba[o] = c.r
            rgba[o + 1] = c.g
            rgba[o + 2] = c.b
            rgba[o + 3] = 255
        }

        let space = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(rgba) as CFData) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: width * 4, space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    /// Encode a `CGImage` to PNG `Data` (for uploading to the pattern service).
    static func pngData(from image: CGImage) -> Data? {
        let data = NSMutableData()
        guard
            let dest = CGImageDestinationCreateWithData(
                data as CFMutableData, UTType.png.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return data as Data
    }

    /// Decode PNG `Data` (the service's tile response) into a `CGImage`.
    static func cgImage(fromPNG data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    /// Write frames as a looping animated GIF with a fixed per-frame delay.
    @discardableResult
    static func writeAnimatedGIF(frames: [CGImage], frameDelay: Double, to url: URL) -> Bool {
        guard frames.count >= 2 else { return false }
        guard
            let dest = CGImageDestinationCreateWithURL(
                url as CFURL, UTType.gif.identifier as CFString, frames.count, nil)
        else { return false }

        let fileProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]  // 0 = loop forever
        ]
        CGImageDestinationSetProperties(dest, fileProps as CFDictionary)

        let frameProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: max(0.02, frameDelay),
                kCGImagePropertyGIFUnclampedDelayTime: max(0.02, frameDelay),
            ]
        ]
        for frame in frames {
            CGImageDestinationAddImage(dest, frame, frameProps as CFDictionary)
        }
        return CGImageDestinationFinalize(dest)
    }

    /// Write a `CGImage` to disk as a PNG.
    @discardableResult
    static func writePNG(_ image: CGImage, to url: URL) -> Bool {
        guard
            let dest = CGImageDestinationCreateWithURL(
                url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { return false }
        CGImageDestinationAddImage(dest, image, nil)
        return CGImageDestinationFinalize(dest)
    }
}
