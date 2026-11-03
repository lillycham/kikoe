import simd
import Testing
@testable import KikoeCore

@Suite struct PaletteFadeTests {
    let a: [Lab] = [Lab(0.2, 0.1, 0), Lab(0.8, 0, -0.1)]
    let b: [Lab] = [Lab(0.6, -0.1, 0.2), Lab(0.4, 0.2, 0)]

    func close(_ p: [Lab], _ q: [Lab]) -> Bool {
        p.count == q.count && zip(p, q).allSatisfy { distance($0, $1) < 1e-5 }
    }

    @Test func smoothstepIsFlatAtTheEndsAndHalfInTheMiddle() {
        #expect(smoothstep(0) == 0)
        #expect(smoothstep(1) == 1)
        #expect(abs(smoothstep(0.5) - 0.5) < 1e-12)
        #expect(smoothstep(-1) == 0)
        #expect(smoothstep(2) == 1)
        #expect(smoothstep(0.1) < 0.1) // eases in
    }

    @Test func startsAtFromAndEndsAtTo() {
        let fade = PaletteFade(from: a, to: b, start: 10, duration: 2)
        #expect(close(fade.value(at: 9), a))
        #expect(close(fade.value(at: 10), a))
        #expect(close(fade.value(at: 12), b))
        #expect(close(fade.value(at: 100), b))
    }

    @Test func isTheMeanHalfway() {
        let fade = PaletteFade(from: a, to: b, start: 0, duration: 2)
        #expect(close(fade.value(at: 1), zip(a, b).map { ($0 + $1) / 2 }))
    }

    @Test func zeroDurationSnaps() {
        let fade = PaletteFade(from: a, to: b, start: 5, duration: 0)
        #expect(close(fade.value(at: 5), b))
        #expect(fade.isFinished(at: 5))
    }

    @Test func stillPaletteIsAlwaysFinished() {
        let fade = PaletteFade(still: a)
        #expect(close(fade.value(at: 3), a))
        #expect(fade.isFinished(at: 0))
    }

    @Test func finishesAtTheEnd() {
        let fade = PaletteFade(from: a, to: b, start: 0, duration: 1)
        #expect(!fade.isFinished(at: 0.5))
        #expect(fade.isFinished(at: 1))
    }

    @Test func retargetingMidFadeDoesNotJump() {
        let fade = PaletteFade(from: a, to: b, start: 0, duration: 2)
        let here = fade.value(at: 0.7)
        let next = fade.retargeted(to: a, at: 0.7, duration: 1)
        #expect(close(next.value(at: 0.7), here))
        #expect(close(next.value(at: 1.7), a))
        #expect(next.start == 0.7 && next.duration == 1)
    }
}
