import simd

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
    Float(population) * (0.35 + min(chroma(lab), 0.2) / 0.2)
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
public func palette(
    from pixels: Pixels,
    count: Int = 5,
    seed: UInt64 = 1
) -> [Lab] {
    guard count > 0 else { return [] }

    var points: [Lab] = []
    points.reserveCapacity(pixels.data.count / 4)

    let data = pixels.data

    for i in stride(from: 0, through: data.count - 4, by: 4) {
        guard data[i + 3] >= PaletteTuning.minAlpha else {
            continue
        }

        let rgb = RGB(data[i], data[i + 1], data[i + 2])
        points.append(rgbToOklab(rgb))
    }

    guard !points.isEmpty else {
        return Array(
            repeating: rgbToOklab(PaletteTuning.fallback),
            count: count
        )
    }

    let result = kmeans(
        points,
        k: count * PaletteTuning.overcluster,
        seed: seed
    )

    struct Cluster {
        let lab: Lab
        let population: Int
        let score: Float
        let index: Int
    }

    let clusters = result.centroids.indices.compactMap { i -> Cluster? in
        let population = result.counts[i]
        guard population > 0 else { return nil }

        let lab = result.centroids[i]

        return Cluster(
            lab: lab,
            population: population,
            score: score(population: population, lab: lab),
            index: i
        )
    }
    .sorted { $0.score > $1.score }

    var picked: [Cluster] = []
    picked.reserveCapacity(count)

    let minDistanceSquared =
        PaletteTuning.minSeparation * PaletteTuning.minSeparation

    for cluster in clusters {
        guard picked.count < count else { break }

        let separated = picked.allSatisfy {
            simd_length_squared($0.lab - cluster.lab) >= minDistanceSquared
        }

        if separated {
            picked.append(cluster)
        }
    }

    for cluster in clusters {
        guard picked.count < count else { break }

        if !picked.contains(where: { $0.index == cluster.index }) {
            picked.append(cluster)
        }
    }

    // Non-empty: there were opaque points, so at least one cluster has a population.
    let colours = picked.map(\.lab)
    return (0..<count).map { colours[$0 % colours.count] }
}

/// How light the mush looks overall, 0–1: the OKLab lightness of the colours, weighted
/// as Mush.metal weights them (the dominant colour gets more of the screen).
public func lightness(of palette: [Lab]) -> Float {
    let weights = palette.indices.map { 1.35 - 0.12 * Float($0) }
    let total = weights.reduce(0, +)
    guard total > 0 else { return 0 }
    return zip(palette, weights).map { $0.l * $1 }.reduce(0, +) / total
}
