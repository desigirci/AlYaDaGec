// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AlYaDaGecCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "AlYaDaGecCore", targets: ["AlYaDaGecCore"])
    ],
    targets: [
        .target(name: "AlYaDaGecCore"),
        .testTarget(name: "AlYaDaGecCoreTests", dependencies: ["AlYaDaGecCore"])
    ]
)
