/// Tuning shared with colourmush's src/extract/palette.ts.
enum PaletteTuning {
    /// Pixels with alpha below this are ignored.
    static let minAlpha: UInt8 = 125
    /// Cluster into `count * overcluster` groups, then pick the best `count`.
    static let overcluster = 3
    /// Two picked colours must be at least this far apart in OKLab.
    static let minSeparation: Float = 0.06
    /// What an image with no opaque pixels gives.
    static let fallback = RGB(128, 128, 128)
}

/// How much a cluster deserves a place in the palette: its population, boosted by
/// its chroma, so that a vivid minority beats a large muddy grey.
/// colourmush: `population * (0.35 + min(chroma, 0.2) / 0.2)`.
func score(population: Int, lab: Lab) -> Float {
    0 // TODO
}

/// The dominant colours of an image as OKLab, most dominant first.
///
/// 1. Convert each opaque pixel to OKLab.
/// 2. Cluster with `kmeans` into `count * overcluster` groups.
/// 3. Drop empty clusters, and sort the rest by `score`, best first.
/// 4. Pick greedily: take a cluster if it is at least `minSeparation` from all picked so far.
/// 5. Too few? Top up with the best clusters not yet picked.
/// 6. Still too few (a flat image)? Repeat the picked colours in order.
///    No opaque pixels at all gives `count` copies of the fallback grey.
///
/// Always returns exactly `count` colours.
public func palette(from pixels: Pixels, count: Int = 5, seed: UInt64 = 1) -> [Lab] {
    [] // TODO
}
