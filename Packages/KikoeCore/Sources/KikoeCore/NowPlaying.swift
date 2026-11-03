import Foundation

/// What is playing, read from the merged adapter state (started with `--micros`).
public struct NowPlaying: Equatable, Sendable {
    /// The app that plays, e.g. `com.spotify.client`.
    public var bundleIdentifier: String
    public var title: String
    public var artist: String?
    public var album: String?
    /// Seconds, if the player knows it.
    public var duration: Double?
    /// Seconds into the track at `timestamp`. Not the position now: see `elapsed(at:)`.
    public var elapsed: Double
    /// When `elapsed` was true. This is when the player last set its state,
    /// not when the line was sent, so it can be minutes old.
    public var timestamp: Date?
    public var playing: Bool
    /// Speed of playback, 0 when paused. On pause, `playing` turns false a line before
    /// `playbackRate` goes away, and on resume it turns true a line before the rate comes
    /// back, so the effective rate is `playing ? (playbackRate ?? 0) : 0`.
    public var rate: Double
    /// Encoded image bytes. It can arrive in a later line than the title.
    public var artwork: Data?
    public var artworkMimeType: String?

    public init(
        bundleIdentifier: String, title: String, artist: String? = nil, album: String? = nil,
        duration: Double? = nil, elapsed: Double = 0, timestamp: Date? = nil,
        playing: Bool = false, rate: Double = 0, artwork: Data? = nil, artworkMimeType: String? = nil
    ) {
        self.bundleIdentifier = bundleIdentifier
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.elapsed = elapsed
        self.timestamp = timestamp
        self.playing = playing
        self.rate = rate
        self.artwork = artwork
        self.artworkMimeType = artworkMimeType
    }

    /// Nil when nothing is playing: an empty state, or one without the keys the adapter
    /// promises (`bundleIdentifier`, `title`).
    public init?(state: AdapterState) {
        guard case .string(let bundle)? = state["bundleIdentifier"],
              case .string(let title)? = state["title"]
        else { return nil }

        func string(_ key: String) -> String? {
            if case .string(let s)? = state[key] { s } else { nil }
        }
        func number(_ key: String) -> Double? {
            if case .number(let n)? = state[key] { n } else { nil }
        }
        let micros = 1_000_000.0
        let playing = state["playing"] == .bool(true)

        self.init(
            bundleIdentifier: bundle,
            title: title,
            artist: string("artist"),
            album: string("album"),
            duration: number("durationMicros").map { $0 / micros },
            elapsed: (number("elapsedTimeMicros") ?? 0) / micros,
            timestamp: number("timestampEpochMicros").map { Date(timeIntervalSince1970: $0 / micros) },
            playing: playing,
            rate: playing ? (number("playbackRate") ?? 0) : 0,
            artwork: string("artworkData").flatMap { Data(base64Encoded: $0) },
            artworkMimeType: string("artworkMimeType"))
    }

    /// The position at `date`, moved on from `timestamp` at `rate`, and kept within
    /// the track. Ask it every frame; the adapter only speaks when something changes.
    public func elapsed(at date: Date) -> Double {
        let moved = timestamp.map { elapsed + date.timeIntervalSince($0) * rate } ?? elapsed
        return min(max(moved, 0), duration ?? .infinity)
    }
}
