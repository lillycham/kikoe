import simd
import Testing
@testable import KikoeCore

/// An image from runs of `(colour, alpha, pixel count)`, one pixel high.
func image(_ runs: [(RGB, UInt8, Int)]) -> Pixels {
    let data = runs.flatMap { c, alpha, n in
        Array(repeating: [c.r, c.g, c.b, alpha], count: n).joined()
    }
    let width = runs.map(\.2).reduce(0, +)
    return Pixels(data: data, width: width, height: 1)
}

/// Opaque runs.
func image(_ runs: [(RGB, Int)]) -> Pixels {
    image(runs.map { ($0.0, 255, $0.1) })
}

func near(_ lab: Lab, _ rgb: RGB) -> Bool {
    distance(lab, rgbToOklab(rgb)) < 0.03
}

@Suite struct PaletteTests {
    let red = RGB(220, 30, 40)
    let green = RGB(30, 200, 80)
    let blue = RGB(40, 60, 230)

    @Test func findsThreeFlatColoursMostDominantFirst() throws {
        let colours = palette(from: image([(red, 300), (green, 200), (blue, 100)]), count: 3)
        try #require(colours.count == 3)
        #expect(near(colours[0], red))
        #expect(near(colours[1], green))
        #expect(near(colours[2], blue))
    }

    @Test func alwaysReturnsCountColoursEvenFromAFlatImage() {
        let colours = palette(from: image([(red, 50)]))
        #expect(colours.count == 5)
        #expect(colours.allSatisfy { near($0, red) })
    }

    @Test func ignoresTransparentPixels() {
        let colours = palette(from: image([(RGB(0, 255, 0), 0, 500), (red, 255, 20)]), count: 2)
        #expect(colours.count == 2)
        #expect(colours.allSatisfy { near($0, red) })
    }

    @Test func fallsBackToGreyForATransparentImage() {
        let colours = palette(from: image([(RGB(0, 0, 0), 0, 10)]), count: 2)
        #expect(colours.count == 2)
        #expect(colours.allSatisfy { near($0, PaletteTuning.fallback) })
    }

    @Test func prefersAVividMinorityOverAMuddyGrey() throws {
        let colours = palette(from: image([(RGB(120, 120, 120), 300), (red, 200)]), count: 2)
        try #require(colours.count == 2)
        #expect(near(colours[0], red))
    }

    @Test func dropsNearDuplicates() throws {
        // Two almost identical reds should not both get a place over the blue.
        let colours = palette(
            from: image([(red, 300), (RGB(222, 32, 42), 300), (blue, 50)]), count: 2)
        try #require(colours.count == 2)
        #expect(near(colours[1], blue))
    }

    @Test func isDeterministic() {
        let img = image([(red, 90), (green, 70), (blue, 50), (RGB(250, 250, 20), 30)])
        #expect(palette(from: img) == palette(from: img))
    }

    @Test func scoreBoostsChromaAndCapsIt() {
        let grey = rgbToOklab(RGB(120, 120, 120))
        let vivid = rgbToOklab(RGB(220, 30, 40))
        #expect(score(population: 100, lab: vivid) > score(population: 100, lab: grey))
        // Above chroma 0.2 the boost stops growing.
        #expect(score(population: 10, lab: Lab(0.6, 0.3, 0)) == score(population: 10, lab: Lab(0.6, 0.4, 0)))
        // A grey of 100 pixels: √100 × 0.35.
        #expect(abs(score(population: 100, lab: Lab(0.5, 0, 0)) - 3.5) < 1e-4)
    }

    @Test func scoreGrowsWithTheRootOfPopulation() {
        let lab = Lab(0.6, 0.2, 0)
        #expect(abs(score(population: 400, lab: lab) / score(population: 100, lab: lab) - 2) < 1e-4)
    }

    @Test func aSmallAccentBeatsMoreShadesOfTheMainHue() {
        // Lots of close pinks (about 0.08 apart: past the old 0.06 gate, well inside the
        // 0.3 reach) and a little cyan. The old rule gave three pinks.
        let accent = RGB(40, 200, 230)
        let colours = palette(
            from: image([(RGB(240, 80, 160), 400), (RGB(215, 60, 140), 300), (RGB(250, 120, 185), 300), (accent, 60)]),
            count: 3)
        #expect(colours.contains { near($0, accent) })
    }
}

@Suite struct LightnessTests {
    @Test func blackAndWhiteAreTheEnds() {
        #expect(lightness(of: Array(repeating: rgbToOklab(RGB(0, 0, 0)), count: 5)) < 1e-4)
        #expect(abs(lightness(of: Array(repeating: rgbToOklab(RGB(255, 255, 255)), count: 5)) - 1) < 1e-3)
    }

    @Test func theDominantColourCountsMore() {
        let dark = Lab(0.2, 0, 0), light = Lab(0.9, 0, 0)
        #expect(lightness(of: [light, dark, dark, dark, dark]) > lightness(of: [dark, dark, dark, dark, light]))
    }

    @Test func emptyIsDark() {
        #expect(lightness(of: []) == 0)
    }
}
