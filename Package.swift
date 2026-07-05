// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MoonlexTelemetryKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "MoonlexTelemetryKit", targets: ["MoonlexTelemetryKit"])
    ],
    dependencies: [
        // The kit is the single place SDK versions are pinned — apps adopting
        // it must drop their direct posthog-ios / sentry-cocoa pins.
        .package(url: "https://github.com/PostHog/posthog-ios.git", from: "3.0.0"),
        .package(url: "https://github.com/getsentry/sentry-cocoa.git", from: "8.0.0"),
    ],
    targets: [
        .target(
            name: "MoonlexTelemetryKit",
            dependencies: [
                .product(name: "PostHog", package: "posthog-ios"),
                .product(name: "Sentry", package: "sentry-cocoa"),
            ]
        )
    ]
)
