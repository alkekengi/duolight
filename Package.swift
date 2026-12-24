// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DuoLight",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "DuoLightCore"),
        .executableTarget(name: "DuoLight", dependencies: ["DuoLightCore"]),
        .executableTarget(name: "DuoLightChecks", dependencies: ["DuoLightCore"]),
        .testTarget(name: "DuoLightTests", dependencies: ["DuoLightCore"]),
    ]
)
