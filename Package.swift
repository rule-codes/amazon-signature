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
        .library(name: "Amazon Signature", targets: ["Amazon Signature"]),
        .library(name: "Amazon Signature HTTP Client", targets: ["Amazon Signature HTTP Client"]),
    ],
    traits: [
        .trait(name: "HTTPClient", description: "Amazon Signature HTTP Client: an http-client that signs each request with Signature Version 4")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/cpu", branch: "main"),
        .package(url: "https://github.com/rule-codes/amazon-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/nist-fips-180", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2104", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-8601-1", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/http", branch: "main"),
        .package(url: "https://github.com/rule-codes/http-client", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
    ],
    targets: [
        .target(
            name: "Amazon Signature",
            dependencies: [
                .product(name: "CPU", package: "cpu"),
                .product(name: "Amazon", package: "amazon-publications"),
                .product(name: "NIST FIPS 180", package: "nist-fips-180"),
                .product(name: "IETF RFC 2104", package: "ietf-rfc-2104"),
                .product(name: "ISO 8601-1", package: "iso-8601-1"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "Amazon Signature HTTP Client",
            dependencies: [
                .target(name: "Amazon Signature"),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["HTTPClient"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["HTTPClient"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["HTTPClient"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["HTTPClient"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["HTTPClient"])),
            ]
        ),
        .testTarget(
            name: "Amazon Signature Tests",
            dependencies: [
                .target(name: "Amazon Signature"),
                .product(name: "ISO 8601-1", package: "iso-8601-1"),
            ]
        ),
        .testTarget(
            name: "Amazon Signature HTTP Client Tests",
            dependencies: [
                .target(name: "Amazon Signature"),
                .target(name: "Amazon Signature HTTP Client"),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["HTTPClient"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["HTTPClient"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["HTTPClient"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["HTTPClient"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["HTTPClient"])),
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
