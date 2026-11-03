import AppKit
import KikoeCore
import SwiftUI

/// Track info and controls over the mush: artwork on the left, text and controls on
/// the right, like Apple Music's full player.
struct NowPlayingOverlay: View {
    var nowPlaying: NowPlaying

    var body: some View {
        GeometryReader { geo in
            let art = min(geo.size.height * 0.5, geo.size.width * 0.32)
            HStack(spacing: art * 0.18) {
                Artwork(data: nowPlaying.artwork, side: art)
                VStack(alignment: .leading, spacing: 18) {
                    Titles(nowPlaying: nowPlaying)
                    Scrubber(nowPlaying: nowPlaying)
                    Controls(playing: nowPlaying.playing, size: 30)
                }
                .frame(width: art * 1.1)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.25), radius: 12)
    }
}

private struct Artwork: View {
    var data: Data?
    var side: CGFloat
    private let radius: CGFloat = 14

    var body: some View {
        Group {
            if let data, let image = NSImage(data: data) {
                Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
            } else {
                Rectangle().fill(.white.opacity(0.12))
                    .overlay(Image(systemName: "music.note").font(.system(size: side * 0.3)).opacity(0.5))
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 24, y: 10)
    }
}

private struct Titles: View {
    var nowPlaying: NowPlaying

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(nowPlaying.title)
                .font(.system(size: 28, weight: .bold))
            Text([nowPlaying.artist, nowPlaying.album].compactMap { $0 }.joined(separator: " — "))
                .font(.system(size: 18, weight: .medium))
                .opacity(0.7)
        }
        .lineLimit(1)
    }
}

/// The position bar. Only this view redraws as time passes.
private struct Scrubber: View {
    var nowPlaying: NowPlaying
    /// While dragging: the fraction under the pointer.
    @State private var dragging: Double?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let duration = nowPlaying.duration ?? 0
            let elapsed = nowPlaying.elapsed(at: context.date)
            let fraction = dragging ?? (duration > 0 ? elapsed / duration : 0)
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.25))
                        Capsule().fill(.white.opacity(0.9)).frame(width: geo.size.width * fraction)
                    }
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { dragging = min(max($0.location.x / geo.size.width, 0), 1) }
                        .onEnded { _ in
                            if let f = dragging, duration > 0 { Adapter.send(.seek(f * duration)) }
                            dragging = nil
                        })
                }
                .frame(height: dragging == nil ? 5 : 8)
                HStack {
                    Text(clock(fraction * duration))
                    Spacer()
                    Text("-" + clock(duration - fraction * duration))
                }
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .opacity(0.6)
            }
            .opacity(duration > 0 ? 1 : 0)
        }
    }

    private func clock(_ seconds: Double) -> String {
        let s = Int(max(0, seconds).rounded(.down))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

private struct Controls: View {
    var playing: Bool
    var size: CGFloat

    var body: some View {
        HStack(spacing: size * 1.4) {
            button("backward.fill", .previous)
            button(playing ? "pause.fill" : "play.fill", .togglePlayPause).font(.system(size: size * 1.3))
            button("forward.fill", .next)
        }
        .font(.system(size: size))
    }

    private func button(_ symbol: String, _ command: Adapter.Command) -> some View {
        Button { Adapter.send(command) } label: {
            Image(systemName: symbol).frame(minWidth: size * 1.4, minHeight: size * 1.4).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
