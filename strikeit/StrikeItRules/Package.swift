// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StrikeItRules",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "StrikeItRules", targets: ["StrikeItRules"]),
    ],
    targets: [
        .target(name: "StrikeItRules"),
        .testTarget(name: "StrikeItRulesTests", dependencies: ["StrikeItRules"]),
    ]
)
