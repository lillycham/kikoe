import Testing
@testable import KikoeCore

@Suite struct OKLabTests {
    @Test func whiteAndBlackAreLightnessOneAndZero() {
        let white = rgbToOklab(RGB(255, 255, 255))
        #expect(abs(white.x - 1) < 1e-4)
        #expect(abs(white.y) < 1e-3)
        #expect(abs(white.z) < 1e-3)
        #expect(abs(rgbToOklab(RGB(0, 0, 0)).x) < 1e-6)
    }

    @Test func pureRedMatchesTheReference() {
        let red = rgbToOklab(RGB(255, 0, 0))
        #expect(abs(red.x - 0.62796) < 1e-4)
        #expect(abs(red.y - 0.22486) < 1e-4)
        #expect(abs(red.z - 0.12585) < 1e-4)
    }

    @Test(arguments: [RGB(12, 200, 99), RGB(250, 3, 130), RGB(128, 128, 128), RGB(0, 0, 255)])
    func roundTripsSRGB(_ rgb: RGB) {
        #expect(oklabToRgb(rgbToOklab(rgb)) == rgb)
    }

    @Test func clampsOutOfGamutColours() {
        // Far more saturated than sRGB can show; must not trap on the UInt8 conversion.
        let rgb = oklabToRgb(Lab(0.7, 0.4, 0.4))
        #expect(rgb.r == 255)
    }

    @Test func greysHaveNoChroma() {
        #expect(chroma(rgbToOklab(RGB(120, 120, 120))) < 1e-3)
        #expect(chroma(rgbToOklab(RGB(220, 30, 40))) > 0.15)
    }
}
