# Adopting dev-standards

Audit of Ticker against dev-standards (`~/apps/dev-standards`, v1.2.0 plus the unreleased
2.0.0 design-assets changes), done 2026-12-20 on the `adopt-standards` branch. Each gap is
tagged with the adoption layer that fixes it, its effort (S/M/L) and its risk.

Baseline build settings, taken before any change for all 6 targets × Debug/Release, are in
the session scratchpad (`before/<Target>-<Config>.txt`).

## Current state

- Targets: `Ticker` (iPhone + iPad, iOS 26.0), `Ticker Watch App` (watchOS 26.0, embedded),
  and a unit and UI test target for each. Shared code lives in `Core/`.
- Every build setting lives in `project.pbxproj`. There are no `.xcconfig` files.
- Schemes: `Ticker` and `Ticker Watch App`, both shared.
- 0.1 went out as a TestFlight beta (the version was bumped to 0.2 on 2025-02-14). No App
  Store release and no tags. `docs/app-store-readiness.md` targets the next TestFlight upload.
- `docs/architecture.md`, `docs/code-reviews/YYYY-MM-DD.md` and `docs/app-store-readiness.md`
  already follow the standard layout.

## Gaps

| # | Gap | Layer | Effort | Risk |
|---|---|---|---|---|
| 1 | No `STANDARDS.md`, `SCHEMES.md`, `.swiftlint.yml`, `.gitattributes`, `.copier-answers.yml`, `Config/` | 2 Template | S | Low |
| 2 | `.gitignore` is GitHub's Xcode template; replace with the managed one | 2 Template | S | Low |
| 3 | `xcuserdata/` is ignored but two files under it are tracked (`Breakpoints_v2.xcbkptlist`, `xcschememanagement.plist`). Stop tracking them | 2 Template | S | Low |
| 4 | `plans/` → `docs/plans/`; update the references in `docs/architecture.md` (the code reviews are never edited, so their old paths stay) | 2 Template | S | Low |
| 5 | `Icons/Ticker Icon.pxd` → `design/app-icon/ticker-icon.pxd`. Delete `Icons/Ticker Icon.png`, which is byte-identical to the PNG in both asset catalogs. Add `design/README.md`. Update the path in `docs/app-store-readiness.md` | 2 Template | S | Low |
| 6 | No `LICENSE` | 2 Template | S | Low |
| 7 | No `CHANGELOG.md`; start it from git history: `[0.1]` (TestFlight beta) and the 0.2 work under `[Unreleased]` | 3 Docs | S | Low |
| 8 | `CLAUDE.md` only imports `AGENTS.md`; reshape to the template (imports, platforms, commands, exceptions) | 3 Docs | S | Low |
| 9 | All build settings in `project.pbxproj`; move them to `Config/` and empty the `buildSettings` blocks | 4 Build settings | L | Medium: a dropped setting can break signing, the watch embed or tests. Caught by the before/after diff |
| 10 | Version numbers disagree: app and watch app 0.2, test targets 1.0. Set once in `Project-App.xcconfig` | 4 Build settings | S | Low |
| 11 | Test targets use team `UU7QAR4ZXB`; the app targets use `D566793B9V` | 4 Build settings | S | Low: test bundles are signed locally only |
| 12 | Test bundle IDs are `com.roedesigns.scanners.*` (a copy-paste leftover); rename to `com.roedesigns.fitness.Ticker.*` | 4 Build settings | S | Low: test bundle IDs aren't published |
| 13 | Schemes are per target, not `Ticker-Development` / `Ticker-Production` | 4 Build settings | M | Low |
| 14 | No SwiftLint baseline; SwiftLint is installed | 5 Lint | S | Low |
| 15 | The app icon is a flat PNG in two asset catalogs, not an Icon Composer `AppIcon.icon` | (later) | M | Low |

## Proposed exceptions

1. **Separate watchOS target.** watchOS can't share the multiplatform target, so "single
   multiplatform target" in `SCHEMES.md` applies only to iOS/iPadOS. The watch target's
   xcconfig sets its own `SDKROOT`, `SUPPORTED_PLATFORMS` and `TARGETED_DEVICE_FAMILY`.
2. **App icon stays a PNG** until it's rebuilt in Icon Composer (gap 15).
3. **Shipped platforms: iOS, iPadOS, watchOS.** The app target also has Xcode's defaults
   "Designed for iPad" on Mac and on Apple Vision Pro (`SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD`,
   `SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD` = YES). They're kept as is, but aren't tested.
## Decisions (2026-12-20)

- Exceptions 1–3 accepted.
- Schemes: create `Ticker-Development` and `Ticker-Production` and remove the per-target
  schemes (gap 13). No exception needed.
- LICENSE: MIT, with the "Artwork" paragraph.
- Mac and Vision Pro "Designed for iPad" availability: kept as is.

## Progress

- [x] 0. Branch, baseline build settings
- [x] 1. Audit (this file)
- [x] 2. Template files. Copier run from dev-standards `82c0393` (`--vcs-ref HEAD`; v1.2.0
  plus the untagged design-assets changes), so `_commit` is `v1.2.0-2-g82c0393`. Run
  `/dev-standards:conform` once v2.0.0 is tagged. `Config/` is created but not yet set as
  base configurations, so effective build settings are unchanged (all 12 diffs empty).
- [x] 3. CLAUDE.md and docs. `CLAUDE.md` reshaped, with the two exceptions. It held no
  architecture text, so nothing moved; the toolchain line in `docs/architecture.md` matches
  the build settings. `CHANGELOG.md` started at `[0.1]`. The commands in `CLAUDE.md` use the
  current scheme names until step 4 renames them.
- [x] 4. Build settings (confirmed in Xcode 2026-12-20). Every `buildSettings` block is
  empty; the project uses `Config/Project-Debug|Release.xcconfig` and one xcconfig per
  target. The before/after diff shows only intended changes:
  - Test targets: version 1.0 → 0.2, team `UU7QAR4ZXB` → `D566793B9V`, bundle IDs
    `com.roedesigns.scanners.*` → `com.roedesigns.fitness.Ticker.*`, and they gain
    `SWIFT_APPROACHABLE_CONCURRENCY = YES`.
  - All targets gain `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`, which needed
    `import Foundation` in `Core/Schedules.swift`.
  - The app gains `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` (agreed 2026-12-20).
  - The other platform's deployment target (watchOS on iOS targets, iOS on watch targets)
    is 26.0 instead of the SDK default 27.3. It has no effect.
  - Schemes: `Ticker-Development`, `TickerWatch-Development` and `Ticker-Production`. The
    watch scheme is a third scheme because one scheme can't test both platforms; recorded
    under the watchOS exception in `CLAUDE.md`.
- [x] 5. Lint baseline. SwiftLint 0.65.1 found 25 existing violations, none from the custom
  `AGENTS.md` rules: `trailing_comma` 17, `type_name` 3, `static_over_final_class` 2,
  `type_body_length` 1, `trailing_whitespace` 1, `empty_count` 1. They're recorded in
  `.swiftlint.baseline`; `swiftlint --baseline .swiftlint.baseline` reports only new ones.
- [x] 6. Finish (2026-12-20). Commits on `adopt-standards`: `7486a06` template, `8c53e06`
  docs, `d93e509` build settings, `4886c1f` lint baseline. Fast-forwarded into `main`
  on 2026-12-20.

## Verified

- Effective build settings diffed for all 6 targets × Debug/Release after steps 2 and 4.
- `Ticker-Development`: all 103 iOS unit tests pass on an iPhone 17 simulator.
- `TickerWatch-Development`: watch unit tests pass on an Apple Watch Series 11 simulator.
- `Ticker-Production`: unsigned Release archive succeeds; the archived `Info.plist` has
  version 0.2 (1), `ITSAppUsesNonExemptEncryption = NO`, and the embedded watch app.
- Opened, built and run in Xcode by the owner.
- Not run: UI tests, signed builds on a device.

## Remaining

- ~~**dev-standards v2.0.0**~~: done 2026-12-20 with `/dev-standards:conform`. The template
  was unchanged from `82c0393`, so only `_commit` moved to `v2.0.0`.
- ~~**App icon**~~ (gap 15): done 2026-12-20. `Ticker/AppIcon.icon` (Icon Composer) ships in
  both targets and the PNG icon sets are gone, so the PNG exception is removed from
  `CLAUDE.md`. The SF Symbols question (`docs/app-store-readiness.md`, B4) is settled: the
  figure is original. Details in `design/app-icon/notes.md`.
- ~~**Lint**~~: done 2026-12-20. The 18 `trailing_comma` and `trailing_whitespace` findings
  were fixed with `swiftlint --fix`. Then the last 7: the watch test classes and files were
  renamed (`TickerWatchAppTests`, `TickerWatchAppUITests`, `TickerWatchAppUITestsLaunchTests`),
  the launch tests use `override static var`, `ActivitySessionTests` was split into
  extensions by section, and the `empty_count` false positive (`session.count` is a rep
  count) has a `swiftlint:disable:next` with its reason. `.swiftlint.baseline` was removed.
- **Release tag:** 0.1 shipped to TestFlight without a tag. Tag each release from now on.
- **`handbook/adoption.md`** in dev-standards: tick off the reps-ticker items, and record the
  third scheme for watch apps as a lesson for the template.
