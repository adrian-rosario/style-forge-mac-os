import CoreGraphics
import Foundation
import Metal
import StyleForgeKit

/// GPU quantize + ordered-dither via a Metal compute kernel.
///
/// `@unchecked Sendable`: `device`/`queue`/`pipeline` are immutable after init,
/// and each `render` call builds its own command buffer + textures, so concurrent
/// calls are safe. `shared` is built with `try?` — a missing GPU/library yields
/// nil, and callers fall back to the CPU `Ditherer`.
final class MetalPixelArtRenderer: @unchecked Sendable {
    static let shared = try? MetalPixelArtRenderer()

    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLComputePipelineState

    private enum RendererError: Error { case noDevice, noQueue, noFunction }

    init() throws {
        guard let device = MTLCreateSystemDefaultDevice() else { throw RendererError.noDevice }
        guard let queue = device.makeCommandQueue() else { throw RendererError.noQueue }
        let library = try device.makeDefaultLibrary(bundle: .module)
        guard let function = library.makeFunction(name: "quantizeDither") else {
            throw RendererError.noFunction
        }
        self.device = device
        self.queue = queue
        self.pipeline = try device.makeComputePipelineState(function: function)
    }

    /// Returns the quantized/dithered image, or nil on any failure (→ CPU fallback).
    func render(
        _ image: PixelBuffer, palette: Palette, ordered: Bool, strength: Double
    ) -> PixelBuffer? {
        let w = image.width, h = image.height
        guard w > 0, h > 0, !palette.colors.isEmpty else { return nil }

        let inDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: false)
        inDesc.usage = [.shaderRead]
        let outDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: false)
        outDesc.usage = [.shaderWrite, .shaderRead]

        guard let inTex = device.makeTexture(descriptor: inDesc),
            let outTex = device.makeTexture(descriptor: outDesc)
        else { return nil }

        var inBytes = [UInt8](repeating: 0, count: w * h * 4)
        for i in 0..<(w * h) {
            let c = image.pixels[i]
            let o = i * 4
            inBytes[o] = c.r
            inBytes[o + 1] = c.g
            inBytes[o + 2] = c.b
            inBytes[o + 3] = 255
        }
        inTex.replace(
            region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: inBytes,
            bytesPerRow: w * 4)

        var paletteData = palette.colors.map {
            SIMD3<Float>(Float($0.r), Float($0.g), Float($0.b))
        }
        var count = UInt32(paletteData.count)
        let order = 4
        var bayer = BayerMatrix.thresholds(order: order).flatMap { $0 }.map { Float($0) }
        var orderU = UInt32(order)
        var spread = Float(ordered ? 48.0 * strength : 0)

        guard
            let paletteBuf = device.makeBuffer(
                bytes: &paletteData,
                length: MemoryLayout<SIMD3<Float>>.stride * paletteData.count, options: []),
            let bayerBuf = device.makeBuffer(
                bytes: &bayer, length: MemoryLayout<Float>.stride * bayer.count, options: []),
            let cmd = queue.makeCommandBuffer(),
            let enc = cmd.makeComputeCommandEncoder()
        else { return nil }

        enc.setComputePipelineState(pipeline)
        enc.setTexture(inTex, index: 0)
        enc.setTexture(outTex, index: 1)
        enc.setBuffer(paletteBuf, offset: 0, index: 0)
        enc.setBytes(&count, length: MemoryLayout<UInt32>.size, index: 1)
        enc.setBuffer(bayerBuf, offset: 0, index: 2)
        enc.setBytes(&orderU, length: MemoryLayout<UInt32>.size, index: 3)
        enc.setBytes(&spread, length: MemoryLayout<Float>.size, index: 4)

        let threadgroup = MTLSize(width: 16, height: 16, depth: 1)
        let groups = MTLSize(width: (w + 15) / 16, height: (h + 15) / 16, depth: 1)
        enc.dispatchThreadgroups(groups, threadsPerThreadgroup: threadgroup)
        enc.endEncoding()
        cmd.commit()
        cmd.waitUntilCompleted()

        var outBytes = [UInt8](repeating: 0, count: w * h * 4)
        outTex.getBytes(
            &outBytes, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
        var pixels = [StyleForgeKit.RGBColor]()
        pixels.reserveCapacity(w * h)
        for i in 0..<(w * h) {
            let o = i * 4
            pixels.append(StyleForgeKit.RGBColor(r: outBytes[o], g: outBytes[o + 1], b: outBytes[o + 2]))
        }
        return PixelBuffer(width: w, height: h, pixels: pixels)
    }
}
