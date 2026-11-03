import simd

/// Tuning shared with colourmush's src/extract/palette.ts.
enum PaletteTuning {
    /// Pixels with alpha below this are ignored.
    static let minAlpha: UInt8 = 125
    /// Cluster into `count * overcluster` groups, then pick the best `count`.
    static let overcluster = 3
    /// OKLab distance at which a candidate counts as fully different from the colours
    /// already picked. Closer than this, its score shrinks in proportion, so a sixth
    /// shade of the same pink loses to a smaller but different colour.
    static let diversityReach: Float = 0.3
    /// What an image with no opaque pixels gives.
    static let fallback = RGB(128, 128, 128)
}

/// How much a cluster deserves a place in the palette: the square root of its population,
/// boosted by its chroma, so that a vivid minority beats a large muddy grey. The root
/// keeps a big area from drowning out accents (colourmush used the plain population).
func score(population: Int, lab: Lab) -> Float {
    Float(population).squareRoot() * (0.35 + min(chroma(lab), 0.2) / 0.2)
}

/// The dominant colours of an image as OKLab, most dominant first.
///
/// 1. Convert each opaque pixel to OKLab.
/// 2. Cluster with `kmeans` into `count * overcluster` groups.
/// 3. Drop empty clusters, and score the rest.
/// 4. Pick greedily: the first is the best `score`; each next one is the best `score`
///    scaled by its distance to the nearest colour picked so far, up to `diversityReach`.
/// 5. Too few clusters (a flat image)? Repeat the picked colours in order.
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
    }

    let clusters = result.centroids.indices.compactMap { i -> Cluster? in
        let population = result.counts[i]
        guard population > 0 else { return nil }

        let lab = result.centroids[i]

        return Cluster(
            lab: lab,
            population: population,
            score: score(population: population, lab: lab)
        )
    }

    // Each pick shrinks the scores of what is close to it, so the colours spread out
    // instead of being shades of one hue. A duplicate scores 0, but is still taken
    // when nothing else is left.
    let reach = PaletteTuning.diversityReach
    var left = clusters
    var picked: [Cluster] = []
    picked.reserveCapacity(count)

    while picked.count < count, !left.isEmpty {
        let weighted = left.map { cluster -> Float in
            let nearest = picked.map { distance($0.lab, cluster.lab) }.min() ?? reach
            return cluster.score * min(nearest, reach) / reach
        }
        // First best on ties, so the result does not depend on how max breaks them.
        let best = weighted.indices.reduce(0) { weighted[$1] > weighted[$0] ? $1 : $0 }
        picked.append(left.remove(at: best))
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
