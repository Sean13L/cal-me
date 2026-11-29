// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "CalMe",
    platforms: [.macOS("26.0")],
    products: [
        .executable(name: "CalMe", targets: ["CalMe"]),
        .executable(name: "calme-mcp", targets: ["calme-mcp"]),
    ],
    targets: [
        .target(name: "CalMeCore", resources: [.process("Resources")]),
        .executableTarget(name: "CalMe", dependencies: ["CalMeCore"], resources: [.process("Resources")]),
        .executableTarget(name: "calme-mcp"),
        .testTarget(name: "CalMeCoreTests", dependencies: ["CalMeCore"], resources: [.copy("Fixtures")]),
    ]
)
