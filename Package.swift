// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "amazon-signature",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Amazon Signature", targets: ["Amazon Signature"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/amazon-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/nist-fips-180", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2104", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-8601", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
    ],
    targets: [
        .target(
            name: "Amazon Signature",
            dependencies: [
                .product(name: "Amazon", package: "amazon-publications"),
                .product(name: "NIST FIPS 180", package: "nist-fips-180"),
                .product(name: "IETF RFC 2104", package: "ietf-rfc-2104"),
                .product(name: "ISO 8601", package: "iso-8601"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .testTarget(
            name: "Amazon Signature Tests",
            dependencies: [
                .target(name: "Amazon Signature"),
                .product(name: "ISO 8601", package: "iso-8601"),
            ]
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
