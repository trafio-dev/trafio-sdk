// swift-tools-version: 5.9
import PackageDescription

// Distribution manifest for Swift Package Manager.
//
// SPM resolves a package by git URL only when Package.swift sits at the
// repository root, so this manifest exposes the Swift package that lives in
// packages/swift. The nested manifest there remains the source of truth for
// package-local development (`cd packages/swift && swift test`).
//
// Consumers:
//   .package(url: "https://github.com/trafio-dev/trafio-sdk.git", branch: "main")
let package = Package(
    name: "Trafio",
    platforms: [.macOS(.v13), .iOS(.v15)],
    products: [
        .library(name: "Trafio", targets: ["Trafio"]),
    ],
    targets: [
        .target(
            name: "Trafio",
            path: "packages/swift/Sources/Trafio"
        ),
        .testTarget(
            name: "TrafioTests",
            dependencies: ["Trafio"],
            path: "packages/swift/Tests/TrafioTests",
            resources: [
                .copy("Resources/url-rewrite.json"),
            ]
        ),
    ]
)
