// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Cast",
    platforms: [
        .iOS(.v18), .macCatalyst(.v18), .macOS(.v15),
        .watchOS(.v11), .tvOS(.v18), .visionOS(.v2),
    ],
    products: [
        .library(name: "Cast", targets: ["Cast"]),
    ],
    targets: [
        .target(
            name: "Cast",
            resources: [.process("Resources/Cast.xcassets")]
        ),
        .testTarget(name: "CastTests", dependencies: ["Cast"]),
    ],
    swiftLanguageModes: [.v6]
)
