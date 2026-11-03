// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KikoeCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "KikoeCore", targets: ["KikoeCore"])],
    targets: [
        .target(name: "KikoeCore"),
        .testTarget(
            name: "KikoeCoreTests", dependencies: ["KikoeCore"],
            // stream.jsonl: a real `mediaremote-adapter stream --micros` capture (pause,
            // scrub, resume, skip), with artwork replaced by short base64 markers.
            resources: [.copy("Fixtures")]),
    ]
)
