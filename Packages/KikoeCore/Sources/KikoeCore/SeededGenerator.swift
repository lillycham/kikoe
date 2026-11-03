/// A small deterministic PRNG, so the same artwork always gives the same palette.
///
/// `RandomNumberGenerator` asks for 64 bits at a time, so a 64-bit generator such as
/// SplitMix64 fits better than colourmush's 32-bit mulberry32. Results need not match
/// colourmush bit for bit; they only need to be the same for the same seed.
///
/// With this, `Int.random(in: 0..<n, using: &gen)` and `Float.random(in: 0..<1, using: &gen)`
/// work as usual.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        0 // TODO
    }
}
