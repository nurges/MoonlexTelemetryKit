// MoonlexTelemetryKit — one configure() for PostHog + Sentry with the standard
// Moonlex taxonomy (moonlex-infra/docs/TELEMETRY.md).
//
// Superwall stays app-side: set `MoonlexTelemetry.eventHook` and forward events
// to Superwall.shared.register there. The kit never links SuperwallKit.

import Foundation
import PostHog
import Sentry
import SwiftUI

public struct TelemetryConfiguration: Sendable {
    public let app: String
    /// nil ⇒ PostHog disabled
    public let posthogKey: String?
    public let posthogHost: String
    /// nil ⇒ Sentry disabled
    public let sentryDSN: String?
    /// "production" | "development"
    public let environment: String

    public init(
        app: String,
        posthogKey: String? = nil,
        posthogHost: String = "https://eu.i.posthog.com",
        sentryDSN: String? = nil,
        environment: String = {
            #if DEBUG
            "development"
            #else
            "production"
            #endif
        }()
    ) {
        self.app = app
        self.posthogKey = posthogKey
        self.posthogHost = posthogHost
        self.sentryDSN = sentryDSN
        self.environment = environment
    }
}

@MainActor
public enum MoonlexTelemetry {
    private static var posthogEnabled = false

    /// Forwarded every event/screen name + properties. Wire Superwall here:
    /// `MoonlexTelemetry.eventHook = { Superwall.shared.register(placement: $0, params: $1) }`
    public static var eventHook: ((String, [String: Any]?) -> Void)?

    private static var appVersion: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        return "\(short)+\(build)"
    }

    /// Call once from the App initializer. Captures `app_launched`.
    public static func configure(_ config: TelemetryConfiguration) {
        if let key = config.posthogKey, !key.isEmpty {
            let phConfig = PostHogConfig(apiKey: key, host: config.posthogHost)
            PostHogSDK.shared.setup(phConfig)
            PostHogSDK.shared.register([
                "app": config.app,
                "app_version": appVersion,
                "environment": config.environment,
            ])
            posthogEnabled = true
        }

        if let dsn = config.sentryDSN, !dsn.isEmpty {
            SentrySDK.start { options in
                options.dsn = dsn
                options.environment = config.environment
                options.tracesSampleRate = 0.05
            }
        }

        event("app_launched")
    }

    /// screen_viewed {screen_name} — taxonomy standard.
    public static func screen(_ name: String, properties: [String: Any]? = nil) {
        var props = properties ?? [:]
        props["screen_name"] = name
        event("screen_viewed", properties: props)
    }

    public static func event(_ name: String, properties: [String: Any]? = nil) {
        if posthogEnabled {
            PostHogSDK.shared.capture(name, properties: properties)
        }
        eventHook?(name, properties)
    }

    /// Identify with an OPAQUE stable user id (backend user id / RevenueCat
    /// app_user_id); email goes in person properties, never as distinct_id.
    public static func identify(userId: String, email: String? = nil) {
        if posthogEnabled {
            PostHogSDK.shared.identify(userId, userProperties: email.map { ["email": $0] })
        }
        if SentrySDK.isEnabled {
            let user = User(userId: userId)
            user.email = email
            SentrySDK.setUser(user)
        }
    }

    /// Client-side purchase event (source: "client" — server webhook capture is
    /// the revenue source of truth; the dashboard prefers non-client events).
    public static func purchase(productId: String, revenue: Decimal, currency: String, source: String = "client") {
        event("purchase_completed", properties: [
            "revenue": (revenue as NSDecimalNumber).doubleValue,
            "currency": currency,
            "product_id": productId,
            "source": source,
        ])
    }

    public static func reset() {
        if posthogEnabled {
            PostHogSDK.shared.reset()
        }
        if SentrySDK.isEnabled {
            SentrySDK.setUser(nil)
        }
    }
}

public extension View {
    /// Fires screen_viewed when the view appears.
    func trackScreen(_ name: String, properties: [String: Any]? = nil) -> some View {
        onAppear {
            MoonlexTelemetry.screen(name, properties: properties)
        }
    }
}
