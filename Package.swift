// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "HelpView",
    platforms: [.iOS(.v17), .macOS(.v14), .visionOS("26.0")],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "HelpView",
            targets: ["HelpView"]
        ),
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "HelpView",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "HelpViewTests",
            dependencies: ["HelpView"],
            // Copied one by one so they land at the top of the test bundle. Copying the
            // folder nests it inside the bundle's own Resources with Swift 6.4's build system.
            resources: [
                .copy("Resources/test_faqs.json"),
                .copy("Resources/test_faqs.plist")
            ]
        ),
    ]
)
