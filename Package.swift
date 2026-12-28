// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AppSwitcher",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "AppSwitcherCore"),
        .executableTarget(name: "AppSwitcher", dependencies: ["AppSwitcherCore"]),
        .testTarget(name: "AppSwitcherCoreTests", dependencies: ["AppSwitcherCore"]),
    ],
    swiftLanguageModes: [.v5]
)
