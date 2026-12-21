# App Store Readiness — 2026-12-20

App version `0.2` (build `1`), commit `7f01020`. Platforms: iOS, iPadOS, watchOS (the watch
app is embedded in the iOS app).

Refreshes the audit of 2026-12-09 (at `64d91c7`). The finding IDs (B1, R1, A1, …) are kept,
so each can be followed across both versions. Code-review IDs (M1, L8, …) refer to
`docs/code-reviews/2026-12-09.md`.

## How this was checked

- Read `CLAUDE.md`, `STANDARDS.md`, `docs/architecture.md`, `CHANGELOG.md`, the previous
  audit, both `Info.plist` files, the watch entitlements, the target xcconfigs and
  `design/app-icon/notes.md`.
- Built and tested with `Ticker-Development` (103 iOS unit tests pass) and
  `TickerWatch-Development` (watch unit tests pass). No compiler warnings.
- Archived with `Ticker-Production` (Release, unsigned). The `.app` is 6.8 MB with the watch
  app embedded. Read the archived `Info.plist` files and asset catalogs.
- Scanned both release binaries for required-reason API symbols (`UserDefaults`, file
  timestamps, `stat`, boot time, disk space, keyboards): none found. Searched the code for
  debug-only paths, test endpoints and URLs: none.
- Launched both apps on simulators (iPhone 17 Pro Max, iPad Pro 13-inch (M5), Apple Watch
  Series 11 (46 mm)): each opens to a working idle screen.
- Store rules consulted on 2026-12-20:
  - [SDK minimum requirements](https://developer.apple.com/news/upcoming-requirements/?id=04282026a)
    and [Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/?id=02032026a):
    since 2026-04-28, uploads must be built with Xcode 26 or later and the iOS 26 / watchOS 26
    SDK or later.
  - [Updated age ratings](https://developer.apple.com/news/?id=ks775ehf) and
    [Age rating updates](https://developer.apple.com/news/upcoming-requirements/?id=07242025a):
    the 13+/16+/18+ questionnaire, plus the Shared Location and Dating and Relationships
    descriptors, which every app must answer by 2027-01-12.
  - [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/).

Not checked: anything on a physical device, signing and upload, the Apple Developer and App
Store Connect accounts, and whether the name is available.

## Verdict

**Not ready for App Store review; nearly ready for internal TestFlight.** The code hasn't
changed in substance since 2026-12-09, so its blockers stand: unused HealthKit on the watch
(B1), the unverified iPhone background-audio mode (B2), and no privacy policy or support URL
(B3). The icon question (B4) and export compliance (C2) are resolved, and the icon is now an
Icon Composer icon.

| Goal | Ready? | What stands in the way |
|---|---|---|
| Internal TestFlight | Nearly | Account setup: App IDs, the App Store Connect record, archive and upload. Fixing B1 first is worthwhile. |
| External TestFlight | No | B1, B2, B3; beta description and feedback email |
| App Store | No | B1–B3, screenshots (A1), metadata (A4), age rating, review notes; risks R1–R5 |

## Status since 2026-12-09

| ID | Then | Now |
|---|---|---|
| B1 HealthKit on the watch | Blocker | **Open.** Entitlement, both `NSHealth…` strings, `workout-processing` and the watch's `UIBackgroundModes: audio` are unchanged. |
| B2 iPhone background audio | Blocker | **Open.** Needs the device test below. |
| B3 Privacy policy and support URL | Blocker | **Open.** No `docs/privacy-policy.md` or `docs/support.md`. |
| B4 Icon figure and the SF Symbols license | Blocker | **Resolved.** The figure is original artwork (`design/app-icon/notes.md`). |
| C2 Export compliance | Warning | **Resolved.** `ITSAppUsesNonExemptEncryption = NO` is in the built app. |
| C3 Privacy manifest | Recommended | Still recommended; still not required. |
| C4 iPhone landscape at large text | Verify | **Open.** The iOS `ContentView` still has no `ScrollView`. |
| A3 App icon | Flat PNG | **Done.** Icon Composer `AppIcon.icon` in both apps. |
| Signing of test targets, tracked `xcuserdata` | Warning | **Resolved** during the dev-standards adoption. |
| R1–R5, A1, A2, A4 | Risks and assets | **Open.** No code or asset changes address them yet. |

## Blockers

Must be fixed before external TestFlight or App Store review.

- [ ] **B1. The watch app declares HealthKit and `workout-processing` but uses neither**
  (Guidelines 2.5.1, 2.5.4, 5.1.1). `Ticker Watch App/Ticker Watch App.entitlements` has
  `com.apple.developer.healthkit`. `Ticker-Watch-App-Info.plist` has `NSHealthShareUsageDescription`
  and `NSHealthUpdateUsageDescription`, both naming "the RepsTicker app" and describing a use
  the app doesn't make, plus `WKBackgroundModes: workout-processing` and
  `UIBackgroundModes: audio`. No HealthKit API is called; the watch's runtime comes from a
  `WKExtendedRuntimeSession` with `physical-therapy`.
  **Fix:** remove the HealthKit entitlement (and the entitlements file if nothing is left),
  both `NSHealth…` strings, `workout-processing` and the watch's `UIBackgroundModes`. Turn
  HealthKit off on the watch App ID. Confirm on a watch that cues continue wrist-down with
  `physical-therapy` alone, and record the decision in `docs/architecture.md`.

- [ ] **B2. iPhone background audio must work as declared, or go** (Guideline 2.5.4).
  `Ticker/Info.plist` declares `UIBackgroundModes: audio`, and reviewers check it by locking
  the phone. The session is deactivated in quiet stretches (code review M4), so rests and
  long holds may be suspended while locked.
  **Fix:** on an iPhone, start reps, lock it and listen for two minutes; repeat with a rest
  and a 60 s hold. If reps survive, keep the mode and say exactly how to hear it in the review
  notes. If nothing survives, remove the mode; the app keeps the screen awake while an
  activity runs, so it works in the foreground.

- [ ] **B3. No privacy policy or support URL** (Guideline 5.1.1(i); required App Store
  Connect fields). Ticker collects nothing: no network calls, no analytics, no stored personal
  data, logs stay on the device.
  **Fix:** write `docs/privacy-policy.md` ("Ticker does not collect, store or share any
  personal data…") and `docs/support.md` (what the app does, a contact email), without
  tables. Publish both with `/dev-standards:sites-page` and enter the URLs in App Store
  Connect.

## Review survivability risks

- [ ] **R1. Thin first screen** (Guideline 4.2). The idle screen is a symbol, "Exercise
  Timer", "Last Reps: 0" and three buttons, which leaves a large empty area on iPad (seen on
  the 13-inch simulator today). Nothing explains the cadence, Hold, the audio-first design,
  Siri or the watch. Mitigations: review notes (draft below); `SiriTipView` or
  `ShortcutsLink`; a short "How it works" sheet with privacy and support links; a better iPad
  layout; screenshots of running states.
- [ ] **R2. Reviewers need a path through audio, the watch and Siri** (Guideline 2.1). A
  confirming cue after a Siri command can be lost (M1), the interruption is handled twice on
  27 (M2), and a failed watch runtime start silently returns to idle (L8). Verify M1 and M2 on
  devices, and give a test script in the review notes.
- [ ] **R3. Third-party names in metadata** (2.3.7, 5.2.1). Keep "Hybrid Calisthenics" out of
  the name, subtitle and keywords; mention it in the description only factually, if at all.
- [ ] **R4. Accessibility claims.** Blue button text on the brown background is about 2.3:1
  (light) and 2.5:1 (dark), below 3:1; the decorative symbol is read by VoiceOver; iPhone cues
  are audio-only. Claim in the Accessibility Nutrition Labels only what holds; fix contrast,
  add `.accessibilityHidden(true)` to the symbol, and consider `sensoryFeedback` on iPhone.
- [ ] **R5. Non-English devices** (M3). English cue text is read by the device language's
  voice. Pin an `en-US` voice until the app is localized, and set the primary language to
  English (U.S.).

## Build and configuration

| Item | Status | Note |
|---|---|---|
| Bundle ID / application ID | ✅ | `com.roedesigns.fitness.Ticker`; watch `…Ticker.watchkitapp`, with `WKCompanionAppBundleIdentifier` set. Test bundle IDs fixed. |
| Version / build number | ✅ | `0.2 (1)`, set once in `Config/Project-App.xcconfig`, so every target agrees. Raise the build for each upload; consider `1.0.0` for the first App Store version. Tag each release (`STANDARDS.md`). |
| SDK and toolchain | ✅ | Built with Xcode 27.3 (iOS 27 / watchOS 27 SDK), above the Xcode 26 / SDK 26 minimum. Deployment targets iOS 26 and watchOS 26. |
| App icon (all platforms) | ✅ | `Ticker/AppIcon.icon` (Icon Composer) in both apps, compiled into each asset catalog with its layers; no placeholder icon. Source and notes in `design/app-icon/`. |
| Usage-description strings | ❌ | iPhone: none needed. Watch: the two `NSHealth…` strings are inaccurate and name another app (B1). |
| Entitlements and capabilities | ❌ | Watch HealthKit unused (B1). iPhone background audio unverified (B2). |
| Privacy manifest | ⚠️ Recommended | None. No required-reason APIs or third-party SDKs, so not required; a minimal `PrivacyInfo.xcprivacy` (no tracking, no data, no reasons) is cheap. |
| Export compliance key | ✅ | `ITSAppUsesNonExemptEncryption = NO` in the built app's `Info.plist`. |
| Release build / production config | ✅ | `Ticker-Production` archives Release with no warnings; no debug-only code, test endpoints or network access. |
| Platform coverage | ✅ / ⚠️ | iPhone, iPad and watch launch and work in simulators. Mac ("Designed for iPad") and Apple Vision Pro availability is on by default but untested (`CLAUDE.md`); untick them in App Store Connect's availability settings so review can't land there. |
| iPhone landscape at large text | ⚠️ Verify | C4: no `ScrollView` in the iOS `ContentView`. |
| Watch independence | Decide | `WKRunsIndependently` isn't set, so the watch app needs the iPhone app. |

## Store assets

| Item | Status | Note |
|---|---|---|
| Screenshots (each required size) | ❌ | None yet (A1). Required: iPhone 6.9" (1320 × 2868), iPad 13" (2064 × 2752), Apple Watch (416 × 496 on Series 11). The simulators above produce exactly these sizes. Show running states (reps, rest, a hold, paused), not the idle screen. Keep them in `design/store/ios/`. |
| App Preview | Recommended | A2: the app is about sound; a 15–30 s preview with captions shows it. |
| Description and keywords | ❌ | None in the repo (A4). The draft below is still accurate. |
| Privacy policy URL | ❌ | B3. |
| Support URL | ❌ | B3. |
| Age rating | To do | Answer the questionnaire, including Shared Location and Dating and Relationships (both "no"). Expect 4+. Required for every app by 2027-01-12. |
| Category | ✅ | `public.app-category.healthcare-fitness`; match it in App Store Connect. |

### Draft metadata (A4)

- **Name** (30 max, must be unique): *Ticker: Rep & Stretch Timer*. The home-screen name stays
  "Ticker".
- **Subtitle** (30 max): *Slow reps, rests, and holds*
- **Promotional text:** *Keep your eyes on your form. Ticker counts every rep out loud.*
- **Description:**
  > Ticker counts slow, controlled reps out loud so you never have to look at a screen.
  > Each 6-second rep follows a steady cadence — 2 seconds engage, 1 second pause,
  > 2 seconds return, 1 second pause — with a spoken rep number and tones at every change.
  >
  > • Reps: counted until you stop, with your total announced at the end.
  > • Rest: a 5-minute rest timer that calls out the time every 30 seconds.
  > • Hold: a two-sided stretch routine — three rounds of left and right holds of 15, 30,
  >   or 60 seconds. Pause and resume any time.
  > • Apple Watch: runs on your wrist with taps and spoken cues, even with your wrist down.
  > • Siri: "Start Ticker", "Rest with Ticker", "Hold 30 seconds with Ticker",
  >   "Pause Ticker", "Resume Ticker", "Stop Ticker".
  > • Plays nicely with your music: other audio is lowered only while Ticker is speaking.
  >
  > Ticker collects no data. No account, no ads, no tracking.
- **Keywords** (100 max): *rep counter,calisthenics,slow reps,interval,stretch
  timer,workout,cadence,tempo,bodyweight,rest timer*

Check the description against the build before publishing: "wrist down" depends on B1's
device check, and the background behavior on B2.

## App Store Connect checklist

- [ ] Developer Program membership and agreements for team `D566793B9V`
- [ ] EU Digital Services Act trader status declared
- [ ] App IDs `com.roedesigns.fitness.Ticker` and `…Ticker.watchkitapp` registered, HealthKit off (B1)
- [ ] App record: a unique name (S1: "Ticker" alone is very likely taken; reserve something like *Ticker: Rep & Stretch Timer* early), primary language English (U.S.), SKU
- [ ] Category Health & Fitness; content rights (bundled original tones, system voices)
- [ ] Age rating questionnaire, including the 2026 descriptors
- [ ] App Privacy label completed: "Data Not Collected"; Privacy Policy URL (B3)
- [ ] Accessibility Nutrition Labels: optional; claim only what R4 supports
- [ ] Availability: untick Mac and Apple Vision Pro
- [ ] Review notes (test account, how to reach features, HealthKit or other data the reviewer may lack): draft below
- [ ] What's New text (from `CHANGELOG.md`, `[Unreleased]`)
- [ ] TestFlight: internal group and "What to Test"; external needs the beta description, feedback email and Beta App Review

### Draft App Review notes

> Ticker is an audio-first exercise timer. Please test with sound on.
>
> iPhone/iPad: tap **Start** — after a 3-second countdown Ticker speaks each rep number with
> tones at each phase (2 s engage, 1 s pause, 2 s back, 1 s pause). Tap **Rest** for a
> 5-minute rest that announces elapsed time every 30 s. Tap **Hold**, choose 15 seconds, for
> a left/right stretch routine; **Pause**/**Resume** are available during it.
> *[Only if B2 is verified:]* During reps you can lock the phone; counting continues.
> The screen stays awake while an activity runs.
>
> Apple Watch: open Ticker on the watch and tap Start. The app uses a physical-therapy
> extended runtime session so cues continue with the wrist lowered.
>
> Siri (no setup needed): "Start Ticker", "Rest with Ticker", "Hold 30 seconds with
> Ticker", "Pause Ticker", "Resume Ticker", "Stop Ticker".
>
> No account, no network access, no data collection.

### Draft "What to Test" for internal testers

1. Rep sets with music playing: is the music lowered for each cue and back up after?
2. Rest and 60 s holds: are the cues on time, and does music come back up between them?
3. Lock the iPhone during reps, then during a rest. Note exactly what you hear (B2).
4. Watch: reps and a stretch with the wrist down, with and without AirPods.
5. Every Siri phrase, app closed and open, on phone and watch. Did you hear "paused",
   "resuming" or "N completed" after each (M1, M2)?
6. Anything late, doubled or missing, with the time and device.

## Documentation gaps for release

- No `docs/privacy-policy.md` or `docs/support.md` (B3).
- No release runbook; `/dev-standards:release` and this file cover it for now.
- `docs/architecture.md` still calls HealthKit and `workout-processing` "unresolved" (B1) and
  says only a manual lock suspends the iPhone app (B2). Update both once decided.
- `README.md` describes only reps (code review D1); store copy will likely start from it.
- The 0.1 TestFlight build was never tagged. Tag `v0.2.0` when 0.2 is uploaded (`STANDARDS.md`).

## Prioritized actions

1. Remove HealthKit, the `NSHealth…` strings, `workout-processing` and the watch audio mode;
   check wrist-down on a watch (B1).
2. Register App IDs, reserve the name, create the record, archive and upload 0.2 (1) for
   internal TestFlight.
3. Run the internal test script; settle background audio (B2) and the Siri cue issues
   (M1, M2).
4. Write and publish the privacy policy and support page (B3); answer the age rating, App
   Privacy and EU trader questions.
5. Pin the speech voice (R5); fix button contrast and hide the decorative symbol (R4); add a
   `ScrollView` on iOS (C4).
6. Add `SiriTipView` and a "How it works" sheet; improve the iPad layout (R1).
7. Capture screenshots for iPhone 6.9", iPad 13" and watch into `design/store/ios/`; record an
   App Preview; finalize the metadata and review notes (A1, A2, A4).
8. Optional: a minimal privacy manifest (C3); decide on `WKRunsIndependently`.
