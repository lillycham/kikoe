import KikoeCore
import SwiftUI
import UniformTypeIdentifiers

/// Owns the palette fade. Until the now-playing source exists, palettes come from
/// images dropped on the window, or from a demo folder that cycles:
///
///     open Kikoe.app --args -KikoeDemoFolder ~/Music/album-art-tests
struct ContentView: View {
    @State private var fade = PaletteFade(still: DemoPalette.dusk)
    @AppStorage("KikoeDemoFolder") private var demoFolder = ""
    /// Seconds each demo image stays before the next fade starts.
    private let demoInterval: Duration = .seconds(8)

    var body: some View {
        MushView(fade: fade)
            .dropDestination(for: URL.self) { urls, _ in
                guard let url = urls.first else { return false }
                Task { await show(url) }
                return true
            }
            .task(id: demoFolder) { await cycle(demoFolder) }
    }

    /// Fades from wherever the mush is now to the palette of the image at `url`.
    private func show(_ url: URL) async {
        // Decoding a 3000px JPEG takes longer than a frame, so keep it off the main actor.
        let next = await Task.detached(priority: .userInitiated) { () -> [Lab]? in
            guard let data = try? Data(contentsOf: url),
                  let pixels = Pixels(imageData: data) else { return nil }
            return KikoeCore.palette(from: pixels)
        }.value
        guard let next else { return }
        fade = fade.retargeted(to: next, at: Date.now.timeIntervalSinceReferenceDate)
    }

    private func cycle(_ folder: String) async {
        guard !folder.isEmpty else { return }
        let dir = URL(fileURLWithPath: (folder as NSString).expandingTildeInPath)
        let images = ((try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: nil)) ?? [])
            .filter { UTType(filenameExtension: $0.pathExtension)?.conforms(to: .image) == true }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        guard !images.isEmpty else { return }
        for url in sequence(state: 0, next: { i in defer { i += 1 }; return images[i % images.count] }) {
            await show(url)
            do { try await Task.sleep(for: demoInterval) } catch { return }
        }
    }
}
