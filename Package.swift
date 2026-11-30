// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GestureWindow",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "GestureWindow", targets: ["GestureWindow"])],
    targets: [
        .target(name: "TrackpadBridge", linkerSettings: [.linkedFramework("CoreFoundation")]),
        .target(name: "GestureCore"),
        .executableTarget(name: "GestureWindow", dependencies: ["GestureCore", "TrackpadBridge"]),
        .testTarget(name: "GestureCoreTests", dependencies: ["GestureCore"])
    ],
    swiftLanguageModes: [.v5]
)
