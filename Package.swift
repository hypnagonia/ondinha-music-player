// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OndinhaPlayer",
    platforms: [.macOS(.v12)],
    products: [
        .executable(name: "OndinhaPlayer", targets: ["OndinhaPlayer"]),
    ],
    targets: [
        // Playback, playlist and formatting logic. No UI, fully unit-tested.
        .target(name: "OndinhaCore"),
        // The AppKit app.
        .executableTarget(name: "OndinhaPlayer", dependencies: ["OndinhaCore"]),
        .testTarget(name: "OndinhaCoreTests", dependencies: ["OndinhaCore"]),
    ]
)
