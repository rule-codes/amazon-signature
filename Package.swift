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
        .package(url: "https://github.com/rule-codes/amazon", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/nist-fips-180-4", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2104", branch: "main"),
    ],
    targets: [
        .target(
            name: "Amazon Signature",
            dependencies: [
                .product(name: "Amazon", package: "amazon"),
                .product(name: "Byte", package: "byte"),
                .product(name: "NIST FIPS 180-4", package: "nist-fips-180-4"),
                .product(name: "NIST FIPS 180-4 Digest", package: "nist-fips-180-4"),
                .product(name: "IETF RFC 2104", package: "ietf-rfc-2104"),
            ]
        ),
        .testTarget(
            name: "Amazon Signature Tests",
            dependencies: [
                .target(name: "Amazon Signature")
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
