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
public func kmeans(_ points: [Lab], k: Int, seed: UInt64 = 1, maxIterations: Int = 20) -> KMeansResult {
    KMeansResult(centroids: [], counts: []) // TODO
}
