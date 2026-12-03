import CoreGraphics
import Foundation
import ImageIO

/// Loads an image as a `CGImage` with its **EXIF orientation baked into the pixels**, so everything
/// downstream (pixelate, palette, dither, export) sees it the way Finder and Preview do.
///
/// Phone cameras commonly store the pixels in one orientation plus an EXIF *orientation* tag telling
/// viewers how to rotate/flip for display. Reading the raw pixels (ignoring the tag) yields a sideways or
/// mirrored image — the classic "my portrait photo came in rotated" bug. Rather than hand-roll the eight
/// EXIF transforms (easy to get subtly wrong), this asks ImageIO to produce a full-resolution image with
/// the transform already applied (`kCGImageSourceCreateThumbnailWithTransform`), which handles all eight
/// orientations correctly.
public enum OrientedImageLoader {

    /// Load from a file URL, upright.
    public static func load(from url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return oriented(from: source)
    }

    /// Load from in-memory image data, upright. (Used by tests, and anywhere bytes are already in hand.)
    public static func load(data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return oriented(from: source)
    }

    private static func oriented(from source: CGImageSource) -> CGImage? {
        // Size the "thumbnail" to the image's own longest side → full resolution, just transformed.
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let pixelWidth = props?[kCGImagePropertyPixelWidth] as? Int ?? 0
        let pixelHeight = props?[kCGImagePropertyPixelHeight] as? Int ?? 0
        let maxDimension = max(pixelWidth, pixelHeight, 1)

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,  // ← bakes the EXIF orientation
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
        ]
        if let upright = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
            return upright
        }
        // Fallback: the untransformed image, if a given format can't take the transform path.
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
}
