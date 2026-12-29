// swift-tools-version:5.9
// Exists only so the rules in Sediment/Core can be tested without Xcode: `swift test`.
// The app itself is built from Sediment.xcodeproj, which compiles the same files.
import PackageDescription

let package = Package(
    name: "SedimentCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "SedimentCore", path: "Sediment/Core"),
        .testTarget(name: "SedimentCoreTests", dependencies: ["SedimentCore"]),
    ]
)
