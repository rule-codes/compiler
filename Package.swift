// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "compiler",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Compiler", targets: ["Compiler"]),
        .library(name: "Compiler Test Support", targets: ["Compiler Test Support"]),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "Compiler",
            dependencies: [],
            path: "Sources/Compiler"
        ),
        .target(
            name: "Compiler Test Support",
            dependencies: [
                .target(name: "Compiler")
            ],
            path: "Tests/Compiler Test Support"
        ),
        .testTarget(
            name: "Compiler Tests",
            dependencies: [
                .target(name: "Compiler Test Support")
            ],
            path: "Tests/Compiler Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
