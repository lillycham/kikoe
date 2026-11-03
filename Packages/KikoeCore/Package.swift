// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KikoeCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "KikoeCore", targets: ["KikoeCore"])],
    targets: [
        .target(name: "KikoeCore"),
        .testTarget(name: "KikoeCoreTests", dependencies: ["KikoeCore"]),
    ]
)
