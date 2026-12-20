// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BetterGICompanion",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "BetterGICompanion", targets: ["BetterGICompanion"])
    ],
    targets: [
        .executableTarget(
            name: "BetterGICompanion",
            path: "Sources/BetterGICompanion"
        )
    ]
)
