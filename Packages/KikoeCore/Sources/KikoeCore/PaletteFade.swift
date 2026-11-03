/// A cross-fade between two palettes in OKLab, as a pure function of time.
///
/// It holds no clock: the view asks for `value(at:)` with the frame's time, the way
/// colourmush's render loop does. Times are seconds on any clock, as long as it is the same one.
public struct PaletteFade: Sendable {
    public var from: [Lab]
    public var to: [Lab]
    public var start: Double
    public var duration: Double

    public init(from: [Lab], to: [Lab], start: Double, duration: Double) {
        self.from = from
        self.to = to
        self.start = start
        self.duration = duration
    }

    /// A palette that is not fading.
    public init(still palette: [Lab]) {
        self.init(from: palette, to: palette, start: 0, duration: 0)
    }

    /// The palette at time `t`: `from` before the start, `to` after the end, and an
    /// eased blend between. A duration of 0 or less snaps to `to`.
    public func value(at t: Double) -> [Lab] {
        [] // TODO
    }

    /// A new fade towards `palette` that starts at `t` from wherever this one is at `t`,
    /// so a track change in the middle of a fade does not jump.
    public func retargeted(to palette: [Lab], at t: Double, duration: Double = 1.2) -> PaletteFade {
        self // TODO
    }

    /// True once the fade has reached `to`, so the caller can stop asking each frame.
    public func isFinished(at t: Double) -> Bool {
        false // TODO
    }
}

/// The easing curve: 3k² − 2k³ for k clamped to 0–1. Flat at both ends.
func smoothstep(_ k: Double) -> Double {
    0 // TODO
}
