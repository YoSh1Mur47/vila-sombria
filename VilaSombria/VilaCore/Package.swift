// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VilaCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "VilaCore", targets: ["VilaCore"])],
    targets: [
        .target(name: "VilaCore", resources: [.process("Resources")]),
        .testTarget(name: "VilaCoreTests", dependencies: ["VilaCore"]),
    ]
)
