// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "micguard",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "micguard",
            path: "Sources/micguard",
            swiftSettings: [
                // AppKit delegate + CoreAudio C callbacks on the main thread;
                // v5 mode keeps that ergonomic without Sendable ceremony.
                .swiftLanguageMode(.v5),
            ],
            linkerSettings: [
                // Embed Info.plist (LSUIElement) so the binary runs as a
                // menu-bar agent with no Dock icon — same trick as Agent Pulse.
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Resources/Info.plist",
                ]),
            ]
        ),
    ]
)
