import Testing
@testable import KikoeCore

@Suite struct SeededGeneratorTests {
    @Test func sameSeedSameSequence() {
        var g = SeededGenerator(seed: 42)
        var h = SeededGenerator(seed: 42)
        let a = (0..<8).map { _ in g.next() }
        let b = (0..<8).map { _ in h.next() }
        #expect(a == b)
    }

    @Test func differentSeedsDiffer() {
        var g = SeededGenerator(seed: 1)
        var h = SeededGenerator(seed: 2)
        #expect(g.next() != h.next())
    }

    @Test func doesNotRepeatAtOnce() {
        var g = SeededGenerator(seed: 0)
        #expect(Set((0..<100).map { _ in g.next() }).count == 100)
    }
}

@Suite struct KMeansTests {
    let points: [Lab] = [Lab(0, 0, 0), Lab(0.1, 0, 0), Lab(5, 5, 5), Lab(5, 5.1, 5)]

    @Test func separatesTwoObviousClusters() {
        let result = kmeans(points, k: 2, seed: 7)
        #expect(result.counts.sorted() == [2, 2])
        let xs = result.centroids.map(\.x).sorted()
        #expect(xs.count == 2)
        if xs.count == 2 {
            #expect(abs(xs[0] - 0.05) < 1e-3)
            #expect(abs(xs[1] - 5) < 1e-3)
        }
    }

    @Test func isDeterministicForASeed() {
        #expect(kmeans(points, k: 2, seed: 3) == kmeans(points, k: 2, seed: 3))
    }

    @Test func clampsKToThePoints() {
        #expect(kmeans(points, k: 10).counts.count == 4)
        #expect(kmeans([], k: 3).counts.isEmpty)
    }

    @Test func countsEveryPoint() {
        #expect(kmeans(points, k: 3, seed: 5).counts.reduce(0, +) == points.count)
    }
}
