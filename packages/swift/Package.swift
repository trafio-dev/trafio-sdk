// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Trafio",
    platforms: [.macOS(.v13), .iOS(.v15)],
    products: [
        .library(name: "Trafio", targets: ["Trafio"]),
    ],
    targets: [
        .target(name: "Trafio"),
        .testTarget(
            name: "TrafioTests",
            dependencies: ["Trafio"],
            resources: [
                .copy("Resources/url-rewrite.json"),
            ]
        ),
    ]
)
