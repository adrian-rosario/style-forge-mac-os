// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StyleForgeKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "StyleForgeKit", targets: ["StyleForgeKit"])
    ],
    targets: [
        // Engine — pure image logic, no UI and no GPU required to test.
        .target(name: "StyleForgeKit"),
        .testTarget(name: "StyleForgeKitTests", dependencies: ["StyleForgeKit"]),
    ],
    // Swift 6 language mode: strict concurrency on from day one.
    swiftLanguageModes: [.v6]
)

// The SwiftUI app target (StyleForgeApp) is added at M2, once the engine is in place.
