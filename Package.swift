// swift-tools-version: 6.1
// Swift 6.1 is required for key paths to static members, which family roots such as
// `SFSymbol.airplane.departure` use to forward to their members.

import PackageDescription

let package = Package(
    name: "SFSymbol",
    platforms: [
        .iOS(.v15), .macOS(.v11), .tvOS(.v15), .watchOS(.v6), .visionOS(.v1),
    ],
    products: [
        .library(name: "SFSymbol", targets: ["SFSymbol"]),
    ],
    targets: [
        .target(
            name: "SFSymbol",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SFSymbolTests",
            dependencies: ["SFSymbol"]
        ),
    ]
)
