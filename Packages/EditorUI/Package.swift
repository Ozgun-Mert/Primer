// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "EditorUI",
    defaultLocalization: "en",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "EditorUI", targets: ["EditorUI"])
    ],
    dependencies: [
        .package(path: "../EditCore"),
        .package(path: "../PhotoEngine"),
    ],
    targets: [
        .target(
            name: "EditorUI",
            dependencies: ["EditCore", "PhotoEngine"],
            resources: [.process("Resources")]
        )
    ]
)
