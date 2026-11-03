import AppKit
import Foundation
import KikoeCore
import os

/// Runs the bundled mediaremote-adapter under /usr/bin/perl. Perl is signed by Apple and
/// holds the MediaRemote entitlement that kikoe cannot have since macOS 15.4.
enum Adapter {
    static let log = Logger(subsystem: "com.lillycham.Kikoe", category: "adapter")

    private static let perl = URL(fileURLWithPath: "/usr/bin/perl")
    private static var script: URL? { Bundle.main.url(forResource: "mediaremote-adapter", withExtension: "pl") }
    private static var framework: URL? { Bundle.main.url(forResource: "MediaRemoteAdapter", withExtension: "framework") }

    /// The now-playing state each time it changes; nil while nothing plays.
    /// The adapter process lives as long as the stream: cancel the consuming task to stop it.
    static func nowPlaying() -> AsyncStream<NowPlaying?> {
        AsyncStream { continuation in
            guard let script, let framework else {
                log.error("adapter files are missing from the app bundle")
                continuation.finish()
                return
            }
            let process = Process()
            process.executableURL = perl
            process.arguments = [script.path, framework.path, "stream", "--micros", "--debounce=100"]
            let out = Pipe()
            let err = Pipe()
            process.standardOutput = out
            process.standardError = err

            // stderr lines are not fatal while the exit code is 0; keep them for Console.
            err.fileHandleForReading.readabilityHandler = { handle in
                let text = String(decoding: handle.availableData, as: UTF8.self)
                if !text.isEmpty { log.notice("adapter: \(text, privacy: .public)") }
            }

            let reader = Task {
                var state: AdapterState = [:]
                var last: NowPlaying?? = .none
                do {
                    for try await line in out.fileHandleForReading.bytes.lines {
                        state = apply(try AdapterMessage(line: line), to: state)
                        let now = NowPlaying(state: state)
                        if last != .some(now) {
                            last = .some(now)
                            continuation.yield(now)
                        }
                    }
                } catch {
                    log.error("adapter output: \(error.localizedDescription, privacy: .public)")
                }
                continuation.finish()
            }

            process.terminationHandler = { p in
                // Upstream: do not restart after a fatal error, so the stream just ends.
                log.notice("adapter exited with status \(p.terminationStatus)")
                err.fileHandleForReading.readabilityHandler = nil
            }

            do {
                try process.run()
                log.notice("adapter started")
            } catch {
                log.error("cannot start adapter: \(error.localizedDescription, privacy: .public)")
                reader.cancel()
                continuation.finish()
                return
            }

            // A child process outlives its parent, so stop it when kikoe quits too.
            // The token is only read once, in onTermination; NotificationCenter is thread-safe.
            nonisolated(unsafe) let quit = NotificationCenter.default.addObserver(
                forName: NSApplication.willTerminateNotification, object: nil, queue: nil
            ) { _ in
                if process.isRunning { process.terminate() }
            }

            continuation.onTermination = { _ in
                NotificationCenter.default.removeObserver(quit)
                reader.cancel()
                if process.isRunning { process.terminate() } // SIGTERM, as upstream expects
            }
        }
    }
}
