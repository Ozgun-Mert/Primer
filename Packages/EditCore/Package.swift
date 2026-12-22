// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "EditCore",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "EditCore", targets: ["EditCore"])
    ],
    targets: [
        .target(name: "EditCore"),
        .testTarget(
            name: "EditCoreTests",
            dependencies: ["EditCore"],
            // The tests read these files from the source folder themselves.
            exclude: ["RecordedFindings"]
        ),
    ]
)
