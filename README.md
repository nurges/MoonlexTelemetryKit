# MoonlexTelemetryKit

Shared iOS telemetry for Moonlex apps: one `configure()` for PostHog + Sentry
with the standard event taxonomy (`moonlex-infra/docs/TELEMETRY.md`). The kit
pins posthog-ios and sentry-cocoa — apps adopting it should remove their direct
SDK pins to avoid SPM resolution conflicts.

```swift
import MoonlexTelemetryKit

@main
struct MyApp: App {
    init() {
        MoonlexTelemetry.configure(TelemetryConfiguration(
            app: "loremark",
            posthogKey: AppSecrets.posthogKey,   // nil ⇒ disabled
            sentryDSN: AppSecrets.sentryDSN      // nil ⇒ disabled
        ))
        // Superwall apps: forward events without the kit linking SuperwallKit
        // MoonlexTelemetry.eventHook = { Superwall.shared.register(placement: $0, params: $1) }
    }
}

SomeView().trackScreen("library")                 // screen_viewed
MoonlexTelemetry.event("image_searched")          // feature events: <object>_<verbed>
MoonlexTelemetry.identify(userId: user.id)        // opaque id; email via parameter → $set
MoonlexTelemetry.purchase(productId: "x", revenue: 9.99, currency: "EUR")
```
