/// An OKLab colour: `x` is lightness (0–1), `y` and `z` are a and b (roughly −0.4–0.4).
///
/// It is a plain `SIMD3<Float>` so that sums, scaling and distances are vector
/// operations, and so that it goes to the shader as a `float3` with no conversion.
public typealias Lab = SIMD3<Float>

extension SIMD3 where Scalar == Float {
    public var l: Float { x }
    public var a: Float { y }
    public var b: Float { z }
}

/// An sRGB colour, each channel 0–255.
public struct RGB: Hashable, Sendable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8

    public init(_ r: UInt8, _ g: UInt8, _ b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }
}
