// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "puasa-cli",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "PuasaCore",
            targets: ["PuasaCore"]
        ),
        .executable(
            name: "puasa",
            targets: ["PuasaCLI"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.3.0"),
    ],
    targets: [
        .target(
            name: "PuasaCore",
            dependencies: [],
            path: "Sources/PuasaCore"
        ),
        .executableTarget(
            name: "PuasaCLI",
            dependencies: [
                "PuasaCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            path: "Sources/PuasaCLI"
        ),
        // Note: Tests require full Xcode (not just Command Line Tools).
        // Uncomment when running with Xcode installed:
        // .testTarget(
        //     name: "PuasaCoreTests",
        //     dependencies: ["PuasaCore"],
        //     path: "Tests/PuasaCoreTests"
        // ),
    ]
)
