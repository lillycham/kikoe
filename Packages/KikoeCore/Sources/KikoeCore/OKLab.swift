import simd

// sRGB <-> OKLab, after Björn Ottosson's reference: https://bottosson.github.io/posts/oklab/
// The constants are the same as colourmush's src/color/oklab.ts and the oklabToSrgb in Mush.metal.

/// sRGB (gamma-encoded, 0–255) to OKLab.
/// Steps: undo the sRGB curve to linear 0–1, multiply by the LMS matrix,
/// take the cube root of each channel, then multiply by the Lab matrix.
public func rgbToOklab(_ c: RGB) -> Lab {
    Lab() // TODO
}

/// OKLab to sRGB. Out-of-gamut channels are clamped to 0–255, then rounded.
public func oklabToRgb(_ c: Lab) -> RGB {
    RGB(0, 0, 0) // TODO
}

/// How colourful a colour is: the length of its (a, b) part. Greys are near 0.
public func chroma(_ c: Lab) -> Float {
    0 // TODO
}

// Distance between two Lab colours is simd's `distance(p, q)`: no wrapper needed.
