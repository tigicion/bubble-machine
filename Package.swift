// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "BubbleMachine",
    platforms: [.iOS("17.0"), .macOS("14.0")],
    products: [
        .executable(name: "BubbleMachine", targets: ["BubbleMachine"])
    ],
    targets: [
        .executableTarget(
            name: "BubbleMachine",
            path: "Sources/BubbleMachine"
        ),
        .testTarget(
            name: "BubbleMachineTests",
            dependencies: ["BubbleMachine"],
            path: "Tests/BubbleMachineTests"
        )
    ]
)
