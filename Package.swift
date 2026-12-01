// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Warble",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "WarbleModel"),
        .testTarget(name: "WarbleModelTests", dependencies: ["WarbleModel"], exclude: ["Playback/Fixtures"]),
    ]
)
