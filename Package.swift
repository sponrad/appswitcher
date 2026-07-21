// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AppSwitcher",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "AppSwitcher", targets: ["AppSwitcher"])
    ],
    dependencies: [
        // Vendored: Command Line Tools cannot compile upstream #Preview macros.
        .package(path: "Vendor/KeyboardShortcuts")
    ],
    targets: [
        .executableTarget(
            name: "AppSwitcher",
            dependencies: [
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts")
            ],
            path: "Sources/AppSwitcher"
        )
    ]
)
