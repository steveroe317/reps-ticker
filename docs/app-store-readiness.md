# App Store Readiness — 2026-12-20

App version `0.2` (build `1`), commit `993d8a9`. Platforms: iOS, iPadOS, watchOS (the watch
app is embedded in the iOS app).

Second refresh today. It follows the audit of 2026-12-20 at `7f01020`, which refreshed the one
of 2026-12-09 at `64d91c7`. The only change since is `993d8a9`, which removes the watch app's
unused HealthKit setup (B1). The finding IDs (B1, R1, A1, …) are kept, so each can be followed
across versions. Code-review IDs (M1, L8, …) refer to
`docs/code-reviews/2026-12-09.md`.

## How this was checked

- Read `CLAUDE.md`, `STANDARDS.md`, `docs/architecture.md`, `CHANGELOG.md`, the previous
  audit, both `Info.plist` files, the target xcconfigs and `design/app-icon/notes.md`. The
  watch entitlements file no longer exists.
- Reviewed `git diff 7f01020..HEAD`: the HealthKit removal, plus its `docs/architecture.md`
  and `CHANGELOG.md` entries. No Swift code changed.
- Built and tested with `Ticker-Development` (iOS unit tests pass) and
  `TickerWatch-Development` (watch unit tests pass). No compiler warnings; SwiftLint clean.
- Archived with `Ticker-Production` (Release, unsigned): no warnings. The `.app` is 6.8 MB
  with the watch app embedded. In the archive, the watch `Info.plist` has only
  `WKBackgroundModes: physical-therapy`, with no `NSHealth…` keys or `UIBackgroundModes`. The
  watch binary doesn't link HealthKit, and the watch target no longer sets
  `CODE_SIGN_ENTITLEMENTS`. The iOS `Info.plist` is unchanged (`UIBackgroundModes: audio`,
  `ITSAppUsesNonExemptEncryption = NO`).
- Scanned both release binaries for required-reason API symbols (`UserDefaults`, file
  timestamps, `stat`, boot time, disk space, keyboards): none found. Searched the code for
  debug-only paths, test endpoints and URLs: none.
- Launched both apps on simulators (iPhone 17 Pro Max, iPad Pro 13-inch (M5), Apple Watch
  Series 11 (46 mm)): each opens to a working idle screen.
- Store rules consulted on 2026-12-20, and checked again for this refresh:
  - [SDK minimum requirements](https://developer.apple.com/news/upcoming-requirements/?id=04282026a)
    and [Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/?id=02032026a):
    since 2026-04-28, uploads must be built with Xcode 26 or later and the iOS 26 / watchOS 26
    SDK or later.
  - [Updated age ratings](https://developer.apple.com/news/?id=ks775ehf) and
    [Age rating updates](https://developer.apple.com/news/upcoming-requirements/?id=07242025a):
    the 13+/16+/18+ questionnaire, plus the Shared Location and Dating and Relationships
    descriptors, which every app must answer by 2027-01-12.
  - [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/).
  - [App Store Connect release notes](https://developer.apple.com/help/app-store-connect/release-notes/):
    uploads built with Xcode 27.3 and the 27.3 SDKs are accepted for the App Store (2026-12-14).
  - [Upcoming Requirements](https://developer.apple.com/support/upcoming-requirements/): no
    new requirement since the first audit today. Apple has warned that reviews may take longer
    from December 20 to 26.

Not checked: anything on a physical device, signing and upload, the Apple Developer and App
Store Connect accounts, and whether the name is available.

## Verdict

**Not ready for App Store review; ready for internal TestFlight once the accounts are set up.**
B1 is resolved: the watch app no longer declares HealthKit, Health usage strings,
`workout-processing` or background audio; on a watch the cues keep playing wrist-down; and
HealthKit is off on the watch App ID (R6). B3 is resolved too: the privacy policy and support
page are live and entered in App Store Connect. B2 is resolved by removing the iPhone's
background-audio mode (2026-12-21): the iPhone app now runs in the foreground only.

| Goal | Ready? | What stands in the way |
|---|---|---|
| Internal TestFlight | Yes, after account setup | The App Store Connect record, archive and upload |
| External TestFlight | No | Beta description and feedback email |
| App Store | No | Screenshots (A1), metadata (A4), age rating, review notes; risks R1–R5 |

## Status since 2026-12-09

"Now" is as of `993d8a9`.

| ID | Then | Now |
|---|---|---|
| B1 HealthKit on the watch | Blocker | **Resolved** (`993d8a9`). The entitlement, both `NSHealth…` strings, `workout-processing` and the watch's `UIBackgroundModes: audio` are gone, audio continues wrist-down on a watch, and HealthKit is off on the App ID (R6). |
| B2 iPhone background audio | Blocker | **Resolved** 2026-12-21 by removing `UIBackgroundModes: audio`. It kept cues going only some of the time; leaving the app now pauses a stretch and stops reps. |
| B3 Privacy policy and support URL | Blocker | **Resolved** 2026-12-21. Both pages are live on roedesigns.com and entered in App Store Connect. |
| B4 Icon figure and the SF Symbols license | Blocker | **Resolved.** The figure is original artwork (`design/app-icon/notes.md`). |
| C2 Export compliance | Warning | **Resolved.** `ITSAppUsesNonExemptEncryption = NO` is in the built app. |
| C3 Privacy manifest | Recommended | Still recommended; still not required. |
| C4 iPhone landscape at large text | Verify | **Open.** The iOS `ContentView` still has no `ScrollView`. |
| A3 App icon | Flat PNG | **Done.** Icon Composer `AppIcon.icon` in both apps. |
| Signing of test targets, tracked `xcuserdata` | Warning | **Resolved** during the dev-standards adoption. |
| R1–R5, A1, A2, A4 | Risks and assets | **Open.** No code or asset changes address them yet. |
| R6 Watch App ID | — | **New and done**, from B1: the wrist-down check passed and HealthKit is off on the App ID. |

## Blockers

Must be fixed before external TestFlight or App Store review.

- [x] **B2. iPhone background audio must work as declared, or go** (Guideline 2.5.4).
  `Ticker/Info.plist` declares `UIBackgroundModes: audio`, and reviewers check it by locking
  the phone. The session is deactivated in quiet stretches (code review M4), so rests and
  long holds may be suspended while locked.
  **Fix:** on an iPhone, start reps, lock it and listen for two minutes; repeat with a rest
  and a 60 s hold. If reps survive, keep the mode and say exactly how to hear it in the review
  notes. If nothing survives, remove the mode; the app keeps the screen awake while an
  activity runs, so it works in the foreground.
  **Done 2026-12-21:** on a device, rests and holds went quiet when locked and reps did once,
  so the mode is removed. Filling the gaps with silent audio would itself break 2.5.4.

- [x] **B3. No privacy policy or support URL** (Guideline 5.1.1(i); required App Store
  Connect fields). Ticker collects nothing: no network calls, no analytics, no stored personal
  data, logs stay on the device.
  **Fix:** write `docs/privacy-policy.md` ("Ticker does not collect, store or share any
  personal data…") and `docs/support.md` (what the app does, a contact email), without
  tables. Publish both with `/dev-standards:sites-page` and enter the URLs in App Store
  Connect.
  **Done 2026-12-21:** both docs are written, using ZoneScope's as a model, and published at
  `https://www.roedesigns.com/reps-ticker/privacy-policy` and
  `https://www.roedesigns.com/reps-ticker/support`. Both URLs are entered in App Store Connect.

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
- [x] **R6. Watch App ID after the HealthKit removal** (B1 follow-up). **Done 2026-12-20.**
  The removal is sound: an `HKWorkoutSession` is never started, so `workout-processing` was
  inert, and the extended runtime session gets its type, `physical-therapy`, from the one
  `WKBackgroundModes` entry left. On a watch, with this build, audio keeps playing while the
  watch face is dark. HealthKit is turned off on the watch App ID,
  `com.roedesigns.fitness.Ticker.watchkitapp`.

## Build and configuration

| Item | Status | Note |
|---|---|---|
| Bundle ID / application ID | ✅ | `com.roedesigns.fitness.Ticker`; watch `…Ticker.watchkitapp`, with `WKCompanionAppBundleIdentifier` set. Test bundle IDs fixed. |
| Version / build number | ✅ | `0.2 (1)`, set once in `Config/Project-App.xcconfig`, so every target agrees. Raise the build for each upload; consider `1.0.0` for the first App Store version. Tag each release (`STANDARDS.md`). |
| SDK and toolchain | ✅ | Built with Xcode 27.3 (iOS 27 / watchOS 27 SDK), above the Xcode 26 / SDK 26 minimum. Deployment targets iOS 26 and watchOS 26. |
| App icon (all platforms) | ✅ | `Ticker/AppIcon.icon` (Icon Composer) in both apps, compiled into each asset catalog with its layers; no placeholder icon. Source and notes in `design/app-icon/`. |
| Usage-description strings | ✅ | None needed on either platform, and none declared. The watch's `NSHealth…` strings are gone (B1). |
| Entitlements and capabilities | ⚠️ | The watch has no entitlements, and its only background mode is `physical-therapy`, which `WatchRuntimeHost` uses; wrist-down verified on a watch. The iPhone app has no background modes (B2). |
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
| Privacy policy URL | ✅ | `https://www.roedesigns.com/reps-ticker/privacy-policy`, from `docs/privacy-policy.md`. Live, loads signed out, and entered in App Store Connect (2026-12-21). |
| Support URL | ✅ | `https://www.roedesigns.com/reps-ticker/support`, from `docs/support.md`. Live and entered in App Store Connect (2026-12-21). Its "Can I lock my iPhone?" answer was rewritten for B2 and must be republished. |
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

Check the description against the build before publishing: "even with your wrist down" is
verified on a watch; on iPhone, Ticker runs only on screen (B2).

## App Store Connect checklist

- [ ] Developer Program membership and agreements for team `D566793B9V`
- [ ] EU Digital Services Act trader status declared
- [x] App IDs `com.roedesigns.fitness.Ticker` and `…Ticker.watchkitapp` registered, HealthKit off on both (confirmed 2026-12-20; it was never on for the iOS App ID)
- [ ] App record: a unique name (S1: "Ticker" alone is very likely taken; reserve something like *Ticker: Rep & Stretch Timer* early), primary language English (U.S.), SKU
- [ ] Category Health & Fitness; content rights (bundled original tones, system voices)
- [ ] Age rating questionnaire, including the 2026 descriptors
- [ ] App Privacy label completed: "Data Not Collected"; Privacy Policy URL entered (done 2026-12-21)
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
> The screen stays awake while an activity runs, and the iPhone app works in the foreground
> only: leaving it pauses a stretch and stops reps.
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
3. Lock the iPhone during a hold, reps and a rest: the hold pauses, reps stop with Last Reps
   kept, and the rest shows the right time when you come back.
4. Watch: reps, a rest and a stretch with the wrist down, with and without AirPods. Do the
   cues continue with the screen dark? (Passed on one watch on 2026-12-20.)
5. Every Siri phrase, app closed and open, on phone and watch. Did you hear "paused",
   "resuming" or "N completed" after each (M1, M2)?
6. Anything late, doubled or missing, with the time and device.

## Documentation gaps for release

- No release runbook; `/dev-standards:release` and this file cover it for now.
- `docs/architecture.md` records the HealthKit decision (B1) and the foreground-only iPhone
  app (B2).
- `README.md` describes only reps (code review D1); store copy will likely start from it.
- The 0.1 TestFlight build was never tagged. Tag `v0.2.0` when 0.2 is uploaded (`STANDARDS.md`).

## Prioritized actions

1. Reserve the name, create the App Store Connect record, archive and upload 0.2 (1) for
   internal TestFlight. Both App IDs are registered, with HealthKit off.
2. Run the internal test script; settle the Siri cue issues (M1, M2).
3. Answer the age rating, App Privacy and EU trader questions. (B3, the privacy policy and
   support page, is done.)
4. Pin the speech voice (R5); fix button contrast and hide the decorative symbol (R4); add a
   `ScrollView` on iOS (C4).
5. Add `SiriTipView` and a "How it works" sheet; improve the iPad layout (R1).
6. Capture screenshots for iPhone 6.9", iPad 13" and watch into `design/store/ios/`; record an
   App Preview; finalize the metadata and review notes (A1, A2, A4). Allow for slower reviews
   over December 20 to 26.
7. Optional: a minimal privacy manifest (C3); decide on `WKRunsIndependently`.
