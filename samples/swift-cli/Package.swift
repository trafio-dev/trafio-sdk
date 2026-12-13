// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "trafio-swift-sample",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(path: "../../packages/swift"),
    ],
    targets: [
        .executableTarget(
            name: "TrafioSwiftSample",
            dependencies: [
                .product(name: "Trafio", package: "swift"),
            ],
            path: "Sources"
        ),
    ]
)
