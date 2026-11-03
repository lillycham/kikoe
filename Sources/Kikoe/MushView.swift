import KikoeCore
import SwiftUI

/// The animated colour mush, drawn by the `mush` stitchable shader in Mush.metal.
struct MushView: View {
    /// Five OKLab colours, most dominant first.
    var palette: [Lab]
    /// The calm settings from lillycham.com; colourmush's own defaults are 1 and 1.
    var speed: Double = 0.5
    var intensity: Float = 0.01
    var grain: Float = 0.04

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    /// The frame colourmush shows when motion is reduced.
    private static let stillTime: Double = 12

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = reduceMotion
                ? Self.stillTime
                : Self.stillTime + context.date.timeIntervalSince(start) * speed
            GeometryReader { geo in
                Rectangle()
                    .colorEffect(ShaderLibrary.mush(
                        .float2(geo.size),
                        // Float precision is fine for the shader: the loop is slow,
                        // and wrapping keeps it accurate after days of uptime.
                        .float(Float(time.truncatingRemainder(dividingBy: 10_000))),
                        .float(intensity),
                        .float(grain),
                        .floatArray(palette.flatMap { [$0.x, $0.y, $0.z] })
                    ))
            }
        }
    }
}
