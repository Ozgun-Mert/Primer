// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "PhotoEngine",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "PhotoEngine", targets: ["PhotoEngine"])
    ],
    dependencies: [
        .package(path: "../EditCore")
    ],
    targets: [
        .target(name: "PhotoEngine", dependencies: ["EditCore"]),
        // A check that CI runs on GitHub's Mac. It is not part of the app.
        .executableTarget(name: "VisionCheck"),
        .testTarget(name: "PhotoEngineTests", dependencies: ["PhotoEngine", "EditCore"]),
    ]
)
