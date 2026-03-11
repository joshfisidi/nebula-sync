// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NebulaSync",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "NebulaSync", targets: ["NebulaSync"])
    ],
    targets: [
        .executableTarget(
            name: "NebulaSync",
            path: "Sources/NebulaSync"
        )
    ]
)
