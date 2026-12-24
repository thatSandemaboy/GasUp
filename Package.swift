// swift-tools-version: 6.0
import PackageDescription

// The app itself is built from GasUp.xcodeproj. This package exists so the
// logic in GasUp/Core can be unit-tested with `swift test`.
let package = Package(
    name: "GasUp",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "GasUpCore", path: "GasUp/Core"),
        .testTarget(name: "GasUpCoreTests", dependencies: ["GasUpCore"], path: "Tests/GasUpCoreTests")
    ]
)
