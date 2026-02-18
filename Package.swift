// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ramadan-swift",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "RamadanCore",
            targets: ["RamadanCore"]
        ),
        .executable(
            name: "ramadan",
            targets: ["RamadanCLI"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.3.0"),
    ],
    targets: [
        .target(
            name: "RamadanCore",
            dependencies: [],
            path: "Sources/RamadanCore"
        ),
        .executableTarget(
            name: "RamadanCLI",
            dependencies: [
                "RamadanCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            path: "Sources/RamadanCLI"
        ),
        // Note: Tests require full Xcode (not just Command Line Tools).
        // Uncomment when running with Xcode installed:
        // .testTarget(
        //     name: "RamadanCoreTests",
        //     dependencies: ["RamadanCore"],
        //     path: "Tests/RamadanCoreTests"
        // ),
    ]
)
