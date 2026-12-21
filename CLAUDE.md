# CLAUDE.md

Ticker: an exercise timer that counts reps, rests and stretch holds on iPhone, iPad and
Apple Watch.

## Standards

This app follows dev-standards. The version is `_commit` in `.copier-answers.yml`.

@STANDARDS.md
@AGENTS.md
@SCHEMES.md

## Shipped platforms

iOS, iPadOS, watchOS. Don't spend effort on other platforms unless asked.

The app target keeps Xcode's default "Designed for iPad" availability on Mac and Apple
Vision Pro. Those aren't tested or supported.

## Common commands

```bash
xcodebuild -project Ticker.xcodeproj -scheme Ticker-Development -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:TickerTests test
xcodebuild -project Ticker.xcodeproj -scheme TickerWatch-Development -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' -only-testing:"Ticker Watch AppTests" test
swiftlint --baseline .swiftlint.baseline
```

## Architecture

See `docs/architecture.md`. Don't repeat it here; add anything new there instead.

## Exceptions to the standards

Deliberate differences from dev-standards. Agents must not "fix" these.

- **Separate watchOS target** (2026-12-20). watchOS can't share the multiplatform target,
  so "single multiplatform target" in `SCHEMES.md` applies only to iOS and iPadOS. The
  watch app target and its test targets set their own `SDKROOT`, `SUPPORTED_PLATFORMS` and
  `TARGETED_DEVICE_FAMILY` in their target xcconfigs. There is also a third scheme,
  `TickerWatch-Development`, for running and testing the watch app: with the iOS app in a
  scheme, Xcode won't run it on a watch destination, and on an iPhone destination it skips
  the watch tests. `Ticker-Development` covers the iOS app (which embeds the watch app) and
  its tests; `Ticker-Production` archives the iOS app.
- **App icon is a PNG** (2026-12-20). Both targets ship `Ticker Icon.png` from an asset
  catalog, not an Icon Composer `AppIcon.icon`, until the icon is rebuilt. Its source is
  `design/app-icon/ticker-icon.pxd`.
