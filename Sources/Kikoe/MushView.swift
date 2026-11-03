import KikoeCore
import SwiftUI

/// The animated colour mush, drawn by the `mush` stitchable shader in Mush.metal.
struct MushView: View {
    /// The palette over time: five OKLab colours, most dominant first.
    /// Times are `Date.timeIntervalSinceReferenceDate`.
    var fade: PaletteFade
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
            // With reduced motion the timeline is paused, so snap to the new palette
            // as colourmush does.
            let palette = reduceMotion ? fade.to : fade.value(at: context.date.timeIntervalSinceReferenceDate)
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
