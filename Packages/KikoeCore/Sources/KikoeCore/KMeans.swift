import simd

public struct KMeansResult: Equatable, Sendable {
    /// One centre per cluster.
    public var centroids: [Lab]
    /// How many points ended up in each cluster, in the same order as `centroids`.
    public var counts: [Int]

    public init(centroids: [Lab], counts: [Int]) {
        self.centroids = centroids
        self.counts = counts
    }
}

/// Lloyd's k-means, seeded with k-means++. Deterministic for a given `seed`.
///
/// - k is clamped to `points.count`; no points gives an empty result.
/// - k-means++: the first centre is a random point; each next centre is a point drawn
///   with probability proportional to its squared distance to the nearest centre so far.
/// - Then alternate: assign each point to its nearest centre, move each centre to the
///   mean of its points. Stop when no assignment changes, or after `maxIterations`.
/// - An empty cluster keeps its old centre.
public func kmeans(
    _ points: [Lab],
    k: Int,
    seed: UInt64 = 1,
    maxIterations: Int = 20
) -> KMeansResult {
    guard !points.isEmpty, k > 0 else {
        return KMeansResult(centroids: [], counts: [])
    }

    let k = min(k, points.count)
    let n = points.count

    // Deterministic PRNG (SplitMix64).
    var rng = SeededGenerator(seed: seed)

    func randomIndex(_ upperBound: Int) -> Int {
        Int.random(in: 0..<upperBound, using: &rng)
    }

    func distanceSquared(_ a: Lab, _ b: Lab) -> Float {
        simd_length_squared(a - b)
    }

    // MARK: - K-means++ initialization

    var centroids: [Lab] = []
    centroids.reserveCapacity(k)
    centroids.append(points[randomIndex(n)])

    var minDistances = [Float](repeating: .infinity, count: n)

    while centroids.count < k {
        let latest = centroids[centroids.count - 1]
        var total = 0.0

        for i in 0..<n {
            let d = distanceSquared(points[i], latest)
            minDistances[i] = min(minDistances[i], d)
            total += Double(minDistances[i])
        }

        guard total > 0 else {
            centroids.append(points[randomIndex(n)])
            continue
        }

        let threshold = rng.nextFloat() * total

        var cumulative = 0.0
        var selected = n - 1

        for i in 0..<n {
            cumulative += Double(minDistances[i])
            if cumulative > threshold {
                selected = i
                break
            }
        }

        centroids.append(points[selected])
    }

    // MARK: - Lloyd's iterations

    var assignments = [Int](repeating: -1, count: n)
    var counts = [Int](repeating: 0, count: k)

    for _ in 0..<max(0, maxIterations) {
        var sums = [Lab](repeating: .zero, count: k)
        var newCounts = [Int](repeating: 0, count: k)
        var changed = false

        // Assign each point to its nearest centroid.
        for i in 0..<n {
            var nearest = 0
            var bestDistance = distanceSquared(points[i], centroids[0])

            for j in 1..<k {
                let d = distanceSquared(points[i], centroids[j])
                if d < bestDistance {
                    bestDistance = d
                    nearest = j
                }
            }

            if assignments[i] != nearest {
                changed = true
                assignments[i] = nearest
            }

            sums[nearest] += points[i]
            newCounts[nearest] += 1
        }

        // Update centroids.
        for j in 0..<k {
            if newCounts[j] > 0 {
                centroids[j] = sums[j] / Float(newCounts[j])
            } else {
                // Reseed empty clusters using a distant point.
                var farthest = 0
                var maxDistance: Float = -.infinity

                for i in 0..<n {
                    let d = distanceSquared(
                        points[i],
                        centroids[assignments[i]]
                    )

                    if d > maxDistance {
                        maxDistance = d
                        farthest = i
                    }
                }

                centroids[j] = points[farthest]
                changed = true
            }
        }

        counts = newCounts

        if !changed {
            break
        }
    }

    // Recompute final counts against the final centroids.
    counts = [Int](repeating: 0, count: k)

    for point in points {
        var nearest = 0
        var bestDistance = distanceSquared(point, centroids[0])

        for j in 1..<k {
            let d = distanceSquared(point, centroids[j])
            if d < bestDistance {
                bestDistance = d
                nearest = j
            }
        }

        counts[nearest] += 1
    }

    return KMeansResult(
        centroids: centroids,
        counts: counts
    )
}
