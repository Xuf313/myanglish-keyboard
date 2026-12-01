// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Myanglish",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "MyanglishCore"),
        .executableTarget(
            name: "Myanglish",
            dependencies: ["MyanglishCore"],
            linkerSettings: [.linkedFramework("InputMethodKit")]
        ),
        .testTarget(name: "MyanglishCoreTests", dependencies: ["MyanglishCore"])
    ],
    swiftLanguageModes: [.v5]
)
