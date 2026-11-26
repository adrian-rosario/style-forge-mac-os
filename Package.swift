// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StyleForgeKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "StyleForgeKit", targets: ["StyleForgeKit"]),
        .executable(name: "StyleForgeApp", targets: ["StyleForgeApp"]),
    ],
    targets: [
        // Engine — pure image logic, no UI and no GPU required to test.
        .target(name: "StyleForgeKit"),
        // SwiftUI macOS app (run with `swift run StyleForgeApp`).
        // The .metal kernel is compiled at runtime from embedded source, so it's
        // excluded here — no metallib resource bundle, no Metal Toolchain needed to
        // build (keeps CI green on runners without the toolchain).
        .executableTarget(
            name: "StyleForgeApp", dependencies: ["StyleForgeKit"],
            exclude: ["PixelArtShaders.metal"]),
        .testTarget(name: "StyleForgeKitTests", dependencies: ["StyleForgeKit"]),
    ],
    // Swift 6 language mode: strict concurrency on from day one.
    swiftLanguageModes: [.v6]
)
