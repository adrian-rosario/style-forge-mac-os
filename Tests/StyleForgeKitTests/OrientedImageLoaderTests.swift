import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@testable import StyleForgeKit

@Suite struct OrientedImageLoaderTests {

    /// A solid `width`×`height` image.
    private func image(width: Int, height: Int) -> CGImage {
        let space = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()!
    }

    /// Encode to TIFF carrying an EXIF orientation tag (TIFF preserves the tag losslessly).
    private func tiff(_ cg: CGImage, orientation: Int) -> Data {
        let data = NSMutableData()
        let dest = CGImageDestinationCreateWithData(
            data as CFMutableData, UTType.tiff.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(
            dest, cg, [kCGImagePropertyOrientation: orientation] as CFDictionary)
        CGImageDestinationFinalize(dest)
        return data as Data
    }

    @Test func portraitTagIsBakedUprightAndSwapsDimensions() throws {
        // 4×2 pixels stored + orientation 6 ("rotate 90° to display") → upright is 2×4.
        let data = tiff(image(width: 4, height: 2), orientation: 6)
        let loaded = try #require(OrientedImageLoader.load(data: data))
        #expect(loaded.width == 2)
        #expect(loaded.height == 4)
    }

    @Test func noOrientationLeavesDimensionsAsStored() throws {
        let data = tiff(image(width: 4, height: 2), orientation: 1)
        let loaded = try #require(OrientedImageLoader.load(data: data))
        #expect(loaded.width == 4)
        #expect(loaded.height == 2)
    }
}
