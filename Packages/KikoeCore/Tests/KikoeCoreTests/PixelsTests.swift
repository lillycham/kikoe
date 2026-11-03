import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import KikoeCore

@Suite struct PixelsTests {
    /// A solid-colour opaque image of the given size.
    func solid(_ c: RGB, width: Int, height: Int) -> CGImage {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(red: CGFloat(c.r) / 255, green: CGFloat(c.g) / 255, blue: CGFloat(c.b) / 255, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()!
    }

    @Test func downscalesTheLongestSide() throws {
        let px = try #require(Pixels(image: solid(RGB(10, 20, 30), width: 600, height: 300)))
        #expect(px.width == 64)
        #expect(px.height == 32)
        #expect(px.data.count == 64 * 32 * 4)
    }

    @Test func neverUpscales() throws {
        let px = try #require(Pixels(image: solid(RGB(10, 20, 30), width: 8, height: 8)))
        #expect(px.width == 8 && px.height == 8)
    }

    @Test func keepsTheColour() throws {
        let px = try #require(Pixels(image: solid(RGB(220, 30, 40), width: 100, height: 100)))
        #expect(Array(px.data[0..<4]) == [220, 30, 40, 255])
    }

    @Test func decodesEncodedBytes() throws {
        let png = NSMutableData()
        let dest = try #require(CGImageDestinationCreateWithData(png, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(dest, solid(RGB(30, 200, 80), width: 600, height: 300), nil)
        #expect(CGImageDestinationFinalize(dest))

        let px = try #require(Pixels(imageData: png as Data))
        #expect(px.width == 64 && px.height == 32)
        #expect(Array(px.data[0..<4]) == [30, 200, 80, 255])
    }

    @Test func rejectsJunkBytes() {
        #expect(Pixels(imageData: Data("not an image".utf8)) == nil)
    }
}
