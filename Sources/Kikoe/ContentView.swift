import KikoeCore
import SwiftUI
import UniformTypeIdentifiers

/// Owns the palette fade. Palettes come from the artwork of whatever is playing,
/// or, for testing, from a demo folder that cycles instead:
///
///     open Kikoe.app --args -KikoeDemoFolder ~/Music/album-art-tests
///
/// An image dropped on the window also sets the palette, until the artwork next changes.
struct ContentView: View {
    @State private var fade = PaletteFade(still: DemoPalette.dusk)
    @State private var nowPlaying: NowPlaying?
    @AppStorage("KikoeDemoFolder") private var demoFolder = ""
    /// Seconds each demo image stays before the next fade starts.
    private let demoInterval: Duration = .seconds(8)

    /// Like Apple Music's full player: after a while with no pointer movement, the
    /// controls fade and the cursor hides, and the artwork and titles stay.
    private let idleAfter: Duration = .seconds(3)
    @State private var lastMove = Date.now
    @State private var idle = false
    @State private var pointerInside = false
    @FocusState private var focused: Bool

    /// How much the white text needs help: 0 for a dark or mid palette, rising to 1
    /// for a very light one. Only the text changes; the mush is never dimmed.
    private var textHelp: Double {
        Double(min(max((lightness(of: fade.to) - 0.55) / 0.3, 0), 1))
    }

    var body: some View {
        ZStack {
            MushView(fade: fade)
            if let nowPlaying {
                NowPlayingOverlay(nowPlaying: nowPlaying, controlsVisible: !idle, textHelp: textHelp)
                    .transition(.opacity)
            }
        }
        // Same length as the palette fade, so the help arrives with the colours.
        .animation(.easeInOut(duration: 1.2), value: textHelp)
        .animation(.easeInOut(duration: 0.6), value: nowPlaying == nil)
        .onContinuousHover { phase in
            switch phase {
            case .active:
                pointerInside = true
                lastMove = .now
                idle = false
            case .ended:
                pointerInside = false
            }
        }
        // Restarts on every move, so it only finishes after `idleAfter` of stillness.
        .task(id: lastMove) {
            try? await Task.sleep(for: idleAfter)
            guard !Task.isCancelled else { return }
            idle = true
            if pointerInside { NSCursor.setHiddenUntilMouseMoves(true) }
        }
        // With the controls hidden most of the time, the keyboard does the same jobs.
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onAppear { focused = true }
        .onKeyPress(.space) { Adapter.send(.togglePlayPause); return .handled }
        .onKeyPress(.leftArrow) { Adapter.send(.previous); return .handled }
        .onKeyPress(.rightArrow) { Adapter.send(.next); return .handled }            .dropDestination(for: URL.self) { urls, _ in
                guard let url = urls.first, let data = try? Data(contentsOf: url) else { return false }
                Task { await show(data) }
                return true
            }
            .task(id: demoFolder) {
                if demoFolder.isEmpty { await follow() } else { await cycle(demoFolder) }
            }
            // Keyed on the artwork, not the track: the artwork often arrives a line
            // after the title, and the same album keeps its palette across tracks.
            .onChange(of: nowPlaying?.artwork) { _, artwork in
                guard let artwork else { return } // keep the last palette until art arrives
                Task { await show(artwork) }
            }
    }

    /// Fades from wherever the mush is now to the palette of the encoded image.
    private func show(_ imageData: Data) async {
        // Decoding a 3000px JPEG takes longer than a frame, so keep it off the main actor.
        let next = await Task.detached(priority: .userInitiated) { () -> [Lab]? in
            Pixels(imageData: imageData).map { KikoeCore.palette(from: $0) }
        }.value
        guard let next else { return }
        fade = fade.retargeted(to: next, at: Date.now.timeIntervalSinceReferenceDate)
    }

    private func follow() async {
        for await np in Adapter.nowPlaying() {
            nowPlaying = np
            Adapter.log.notice("now playing: \(np.map { "\($0.title) – \($0.artist ?? "?")" } ?? "nothing", privacy: .public)")
        }
    }

    private func cycle(_ folder: String) async {
        let dir = URL(fileURLWithPath: (folder as NSString).expandingTildeInPath)
        let images = ((try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: nil)) ?? [])
            .filter { UTType(filenameExtension: $0.pathExtension)?.conforms(to: .image) == true }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        guard !images.isEmpty else { return }
        for url in sequence(state: 0, next: { i in defer { i += 1 }; return images[i % images.count] }) {
            if let data = try? Data(contentsOf: url) { await show(data) }
            do { try await Task.sleep(for: demoInterval) } catch { return }
        }
    }
}
