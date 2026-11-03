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
        state &+= 0x9e37_79b9_7f4a_7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
        z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
        return z ^ (z >> 31)
    }
    mutating func nextFloat() -> Float64 {
        Float64(next() >> 11) * 0x1.0p-53
    }
}
