// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GestureWindow",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "GestureWindow", targets: ["GestureWindow"]),
        .executable(name: "GestureWindowUpdater", targets: ["GestureWindowUpdater"])
    ],
    targets: [
        .target(name: "TrackpadBridge", linkerSettings: [.linkedFramework("CoreFoundation")]),
        .target(name: "GestureCore"),
        .executableTarget(name: "GestureWindow", dependencies: ["GestureCore", "TrackpadBridge"]),
        .executableTarget(name: "GestureWindowUpdater"),
        .testTarget(name: "GestureCoreTests", dependencies: ["GestureCore"]),
        .testTarget(name: "GestureWindowTests", dependencies: ["GestureWindow", "GestureCore"])
    ],
    swiftLanguageModes: [.v5]
)
