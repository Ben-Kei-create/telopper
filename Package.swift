// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Telopper",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "TelopperCore", targets: ["TelopperCore"])],
    targets: [
        .target(name: "TelopperCore", resources: [.process("Resources")]),
        .testTarget(name: "TelopperCoreTests", dependencies: ["TelopperCore"])
    ]
)
