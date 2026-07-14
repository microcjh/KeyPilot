// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "KeyPilot",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "KeyPilotCore", targets: ["KeyPilotCore"]),
        .library(name: "KeyPilotApplication", targets: ["KeyPilotApplication"]),
        .library(name: "KeyPilotMacOS", targets: ["KeyPilotMacOS"]),
        .executable(name: "KeyPilotApp", targets: ["KeyPilotApp"]),
        .executable(name: "KeyPilotProbe", targets: ["KeyPilotProbe"]),
    ],
    targets: [
        .target(name: "KeyPilotCore"),
        .target(
            name: "KeyPilotApplication",
            dependencies: ["KeyPilotCore"]
        ),
        .target(
            name: "KeyPilotMacOS",
            dependencies: ["KeyPilotCore", "KeyPilotApplication"]
        ),
        .executableTarget(
            name: "KeyPilotApp",
            dependencies: ["KeyPilotCore", "KeyPilotApplication", "KeyPilotMacOS"]
        ),
        .executableTarget(
            name: "KeyPilotProbe",
            dependencies: ["KeyPilotMacOS"]
        ),
        .testTarget(
            name: "KeyPilotCoreTests",
            dependencies: ["KeyPilotCore"],
            path: "tests/KeyPilotCoreTests"
        ),
        .testTarget(
            name: "KeyPilotApplicationTests",
            dependencies: ["KeyPilotApplication", "KeyPilotCore"],
            path: "tests/KeyPilotApplicationTests"
        ),
        .testTarget(
            name: "KeyPilotMacOSTests",
            dependencies: ["KeyPilotMacOS", "KeyPilotCore"],
            path: "tests/KeyPilotMacOSTests"
        ),
    ]
)
