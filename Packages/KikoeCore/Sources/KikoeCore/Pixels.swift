import CoreGraphics
import Foundation
import ImageIO

/// RGBA pixels, 8 bits a channel, row by row. Like the DOM's `ImageData`, so
/// palette code can be tested without decoding an image.
public struct Pixels: Sendable {
    /// `width * height * 4` bytes: r, g, b, a for each pixel. Not premultiplied.
    public var data: [UInt8]
    public var width: Int
    public var height: Int

    public init(data: [UInt8], width: Int, height: Int) {
        precondition(
            data.count == width * height * 4, "Pixels: data is not width * height * 4 bytes")
        self.data = data
        self.width = width
        self.height = height
    }
}

extension Pixels {
    /// Draws `image` into an sRGB buffer whose longest side is at most `sampleSize`.
    /// Artwork is usually 600px or more; 64px is plenty for a palette and keeps k-means cheap.
    public init?(image: CGImage, sampleSize: Int = 64) {
        let scale = min(1, Double(sampleSize) / Double(max(image.width, image.height)))
        let width = max(1, Int((Double(image.width) * scale).rounded()))
        let height = max(1, Int((Double(image.height) * scale).rounded()))

        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
            // CoreGraphics only draws premultiplied RGBA. Artwork is almost always
            // opaque, where premultiplied and straight alpha are the same.
            guard
                let ctx = CGContext(
                    data: buffer.baseAddress, width: width, height: height,
                    bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                )
            else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.init(data: data, width: width, height: height)
    }

    /// Decodes encoded image bytes (JPEG, PNG, …), such as the artwork a now-playing
    /// source sends. ImageIO decodes straight to a small thumbnail, so a 3000px cover
    /// is never decoded at full size.
    public init?(imageData: Data, sampleSize: Int = 64) {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: sampleSize * 4,
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options)
        else { return nil }
        self.init(image: image, sampleSize: sampleSize)
    }
}
