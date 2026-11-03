import simd

// sRGB <-> OKLab, after Björn Ottosson's reference: https://bottosson.github.io/posts/oklab/
// The constants are the same as colourmush's src/color/oklab.ts and the oklabToSrgb in Mush.metal.

/// sRGB (gamma-encoded, 0–255) to OKLab.
/// Steps: undo the sRGB curve to linear 0–1, multiply by the LMS matrix,
/// take the cube root of each channel, then multiply by the Lab matrix.
public func rgbToOklab(_ c: RGB) -> Lab {
    func linearize(_ value: UInt8) -> Float {
        let x = Float(value) / 255.0
        return x <= 0.04045
            ? x / 12.92
            : powf((x + 0.055) / 1.055, 2.4)
    }

    let r = linearize(c.r)
    let g = linearize(c.g)
    let b = linearize(c.b)

    // 2. Linear RGB → LMS
    let l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    let m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    let s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b

    // 3. Cube root each LMS channel
    let l_ = cbrtf(l)
    let m_ = cbrtf(m)
    let s_ = cbrtf(s)

    // 4. LMS → OKLab
    return Lab(
        0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
        1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
        0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
    )
}

/// OKLab to sRGB. Out-of-gamut channels are clamped to 0–255, then rounded.
public func oklabToRgb(_ c: Lab) -> RGB {
    func encode(_ value: Float) -> UInt8 {
        let x: Float

        if value <= 0.0031308 {
            x = 12.92 * value
        } else {
            x = 1.055 * powf(value, 1.0 / 2.4) - 0.055
        }

        let clamped = min(255, max(0, (x * 255).rounded()))
        return UInt8(clamped)
    }

    let l_ = c.l + 0.3963377774 * c.a + 0.2158037573 * c.b
    let m_ = c.l - 0.1055613458 * c.a - 0.0638541728 * c.b
    let s_ = c.l - 0.0894841775 * c.a - 1.2914855480 * c.b

    let l = l_ * l_ * l_
    let m = m_ * m_ * m_
    let s = s_ * s_ * s_

    // 3. LMS → linear RGB
    let r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    let g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    let b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s

    return RGB(
        encode(r),
        encode(g),
        encode(b)
    )
}

/// How colourful a colour is: the length of its (a, b) part. Greys are near 0.
public func chroma(_ c: Lab) -> Float {
    hypotf(c.a, c.b)
}

// Distance between two Lab colours is simd's `distance(p, q)`: no wrapper needed.
