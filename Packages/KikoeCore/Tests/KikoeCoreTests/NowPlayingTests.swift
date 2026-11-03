import Foundation
import Testing
@testable import KikoeCore

@Suite struct AdapterMessageTests {
    @Test func decodesALine() throws {
        let m = try AdapterMessage(line: #"{"type":"data","diff":true,"payload":{"playing":false,"playbackRate":null,"elapsedTimeMicros":157508000}}"#)
        #expect(m.diff)
        #expect(m.payload["playing"] == .bool(false))
        #expect(m.payload["playbackRate"] == .null)
        #expect(m.payload["elapsedTimeMicros"] == .number(157_508_000))
    }

    @Test func keepsNumbersAndBoolsApart() throws {
        // A rate of 1 is a number, not `true`.
        let m = try AdapterMessage(line: #"{"type":"data","diff":false,"payload":{"playbackRate":1,"playing":true}}"#)
        #expect(m.payload["playbackRate"] == .number(1))
        #expect(m.payload["playing"] == .bool(true))
    }

    @Test func aDiffOverwritesAndDeletes() {
        let state: AdapterState = ["title": .string("a"), "playbackRate": .number(1), "playing": .bool(true)]
        let next = apply(
            AdapterMessage(diff: true, payload: ["playbackRate": .null, "playing": .bool(false)]), to: state)
        #expect(next == ["title": .string("a"), "playing": .bool(false)])
    }

    @Test func aFullMessageReplacesAndDropsNulls() {
        let state: AdapterState = ["title": .string("old"), "album": .string("old album")]
        let next = apply(AdapterMessage(diff: false, payload: ["title": .string("new"), "artist": .null]), to: state)
        #expect(next == ["title": .string("new")])
    }
}

/// Replays a real capture: start, late artwork, pause, scrub while paused, resume, scrub, skip.
@Suite struct StreamReplayTests {
    /// The state after each line of the fixture, in order.
    let states: [NowPlaying?]

    init() throws {
        let url = try #require(Bundle.module.url(forResource: "stream", withExtension: "jsonl", subdirectory: "Fixtures"))
        let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
        var state: AdapterState = [:]
        var states: [NowPlaying?] = []
        for line in lines {
            state = apply(try AdapterMessage(line: line), to: state)
            states.append(NowPlaying(state: state))
        }
        self.states = states
    }

    @Test func hasTenLines() {
        #expect(states.count == 10)
    }

    @Test func startsWithNothing() {
        #expect(states[0] == nil)
    }

    @Test func readsTheFirstSnapshot() throws {
        let np = try #require(states[1])
        #expect(np.title == "Enjoy the Silence")
        #expect(np.artist == "Depeche Mode")
        #expect(np.bundleIdentifier == "com.spotify.client")
        #expect(np.playing && np.rate == 1)
        #expect(abs(np.elapsed - 151.884) < 1e-6)
        #expect(abs((np.duration ?? 0) - 372.826) < 1e-6)
        #expect(np.artwork == nil) // the mime type came first; the bytes come next line
    }

    @Test func artworkArrivesLate() throws {
        let np = try #require(states[2])
        let art = try #require(np.artwork)
        #expect(String(decoding: art, as: UTF8.self) == "fixture artwork late 48860")
        #expect(np.title == "Enjoy the Silence")
    }

    @Test func pauseStopsTheClockBeforeTheRateGoes() throws {
        let np = try #require(states[3])
        #expect(!np.playing)
        #expect(np.rate == 0) // playbackRate is still 1 in this line
    }

    @Test func pausedPositionDoesNotMove() throws {
        let np = try #require(states[5]) // scrubbed while paused
        #expect(abs(np.elapsed - 219.217) < 1e-6)
        let later = (np.timestamp ?? .now).addingTimeInterval(60)
        #expect(abs(np.elapsed(at: later) - 219.217) < 1e-6)
    }

    @Test func resumeWaitsForTheRate() throws {
        #expect(states[6]?.playing == true)
        #expect(states[6]?.rate == 0) // playing again, rate not back yet
        #expect(states[7]?.rate == 1)
    }

    @Test func playingPositionMovesOn() throws {
        let np = try #require(states[8]) // scrubbed back while playing
        let t = try #require(np.timestamp)
        #expect(abs(np.elapsed(at: t.addingTimeInterval(2)) - (183.156 + 2)) < 1e-6)
    }

    @Test func skipReplacesEverything() throws {
        let np = try #require(states[9])
        #expect(np.title == "I Ran (So Far Away)")
        #expect(np.artist == "A Flock Of Seagulls")
        #expect(np.elapsed == 0)
        #expect(np.artwork != states[2]?.artwork)
    }
}

@Suite struct ElapsedTests {
    let start = Date(timeIntervalSince1970: 1_000)

    @Test func staysWithinTheTrack() {
        let np = NowPlaying(bundleIdentifier: "x", title: "t", duration: 10, elapsed: 9, timestamp: start, playing: true, rate: 1)
        #expect(np.elapsed(at: start.addingTimeInterval(30)) == 10)
        #expect(np.elapsed(at: start.addingTimeInterval(-30)) == 0)
    }

    @Test func noTimestampMeansNoMovement() {
        let np = NowPlaying(bundleIdentifier: "x", title: "t", elapsed: 5, playing: true, rate: 1)
        #expect(np.elapsed(at: .now) == 5)
    }
}
