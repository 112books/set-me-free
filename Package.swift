// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SetMeFree",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "SetMeFree", path: "Sources/SetMeFree")
    ]
)
