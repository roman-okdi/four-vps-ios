// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "FourVPS",
    platforms: [
        .iOS(.v16),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "FourVPS",
            targets: ["FourVPS"]
        ),
    ],
    targets: [
        .target(
            name: "FourVPS"
        ),
        .testTarget(
            name: "FourVPSTests",
            dependencies: ["FourVPS"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
