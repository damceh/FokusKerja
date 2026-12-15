// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FokusKerja",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "FokusKerja",
            path: "Sources/FokusKerja"
        ),
        .testTarget(
            name: "FokusKerjaTests",
            dependencies: ["FokusKerja"],
            path: "Tests/FokusKerjaTests"
        )
    ]
)
