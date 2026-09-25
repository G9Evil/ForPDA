// swift-tools-version:5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "4PDA_iOS_Native",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .executable(
            name: "4PDA_iOS_Native",
            targets: ["4PDA_iOS_Native"]
        ),
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "4PDA_iOS_Native",
            dependencies: [],
            path: "Sources/4PDA_iOS_Native",
            resources: [
                .copy("Resources")
            ]
        ),
    ]
)
