// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "StrikeItRules",
    platforms: [.iOS(.v26), .macOS(.v15)],
    products: [
        .library(name: "StrikeItRules", targets: ["StrikeItRules"]),
    ],
    targets: [
        .target(name: "StrikeItRules"),
        .testTarget(name: "StrikeItRulesTests", dependencies: ["StrikeItRules"]),
    ]
)
