// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SupplementWatchCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "SupplementWatchCore",
            targets: ["SupplementWatchCore"]
        ),
    ],
    targets: [
        .target(
            name: "SupplementWatchCore"
        ),
        .testTarget(
            name: "SupplementWatchCoreTests",
            dependencies: ["SupplementWatchCore"]
        ),
    ]
)