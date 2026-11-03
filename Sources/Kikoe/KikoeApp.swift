import KikoeCore
import SwiftUI

@main
struct KikoeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .ignoresSafeArea()
                .frame(minWidth: 480, minHeight: 320)
        }
        .windowStyle(.hiddenTitleBar)
    }
}

/// The palette shown before any artwork arrives.
enum DemoPalette {
    /// OKLab triples, most dominant first.
    static let dusk: [Lab] = [
        Lab(0.35, 0.08, -0.15), // violet
        Lab(0.55, 0.20, -0.05), // magenta
        Lab(0.72, 0.08, 0.14),  // orange
        Lab(0.60, -0.10, -0.02), // teal
        Lab(0.25, 0.00, -0.10), // navy
    ]
}
