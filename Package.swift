// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "DefaultAppManager",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "DefaultAppManager",
            dependencies: [],
            exclude: ["Info.plist"],
            resources: [
                .process("icon.png")
            ],
            linkerSettings: [
                .unsafeFlags(["-framework", "AppKit"]),
                .unsafeFlags(["-framework", "SwiftUI"])
            ]
        ),
    ]
)
