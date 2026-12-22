# App Store Readiness — 2026-12-22

App version `0.2` (build `1`), commit `b2a7c68`. Platforms: iOS, iPadOS, watchOS (the watch
app is embedded in the iOS app).

This refresh follows the audit of 2026-12-20 at `993d8a9`. Since then:
- `3ccf49d` and `828142e` added the privacy policy and support page and recorded their live
  URLs (B3);
- `2935279` removed the iPhone's background-audio mode, and the iPhone app now runs in the
  foreground only (B2);
- `b2a7c68` recorded the republished support page.

Finding IDs (B1, R1, A1, …) are kept, so each can be followed across versions. Code-review IDs
(M1, L8, …) refer to `docs/code-reviews/2026-12-09.md`.

## How this was checked

- Read `CLAUDE.md`, `STANDARDS.md`, `docs/architecture.md`, `CHANGELOG.md`, `README.md`,
  `docs/support.md`, the previous audit, the watch `Info.plist` and the target xcconfigs.
- Reviewed `git diff 993d8a9..HEAD`.
  - `Ticker/Info.plist` is deleted, and `INFOPLIST_FILE` is gone from `Config/Ticker.xcconfig`.
  - `ActivitySession.appDidEnterBackground()` was added, and the iOS `TickerApp` calls it when
    the scene phase reaches `.background`.
  - The Resume intent now opens the app.
  - Four unit tests were added.
- Built and tested with `Ticker-Development` (the iOS unit tests pass) and
  `TickerWatch-Development` (the watch unit tests pass). No compiler warnings; SwiftLint is
  clean (0 violations in 63 files).
- Archived with `Ticker-Production` (Release, unsigned), with no warnings. The `.app` is
  6.8 MB with the watch app embedded.
  - The iOS `Info.plist` has no `UIBackgroundModes`, no usage-description strings, and
    `ITSAppUsesNonExemptEncryption = false`.
  - The watch `Info.plist` has only `WKBackgroundModes: physical-therapy` and
    `WKCompanionAppBundleIdentifier`.
  - No `PrivacyInfo.xcprivacy`.
- Scanned both release binaries' imported symbols for required-reason APIs (`UserDefaults`,
  file timestamps, `stat`, boot time, disk space, keyboards): none found.
- Launched the app on the iPhone 17 simulator: it opens to a working idle screen.
- The user ran the foreground-only behaviour on an iPhone on 2026-12-22, and it passed. A
  stretch pauses, reps stop with Last Reps kept, and a rest keeps time. The support page was
  republished the same day.
- Store rules consulted on 2026-12-22:
  - [Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/):
    - uploads must be built with Xcode 26 or later and the iOS 26 / watchOS 26 SDK or later
      (since 2026-04-28);
    - no new minimum is announced for the coming months.
  - [Age rating declarations](https://developer.apple.com/news/?id=yxkh08us) (2026-11-02):
    - the Shared Location and Dating and Relationships descriptors are in App Store Connect
      from 2026-11-16;
    - they're required with any submission, and every app must have them by 2027-01-12.
  - [iPhone Duo screenshots](https://developer.apple.com/news/?id=kkphp5qo) (2026-10-05):
    - optional now, and they earn an "optimized for iPhone Duo" badge;
    - required from April 2027 for submitted apps.
    - Apple's screenshot page words the requirement as applying to apps built with the iOS
      27.1 SDK or later, which includes this build (27.3 SDK).
  - [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/):
    the iPhone, iPad, Apple Watch and iPhone Duo sizes below.
  - [App Store Connect release notes](https://developer.apple.com/help/app-store-connect/release-notes/):
    uploads built with Xcode 27.3 and the 27.3 SDKs are accepted (2026-12-14).
  - The previous audit noted slower reviews over December 20 to 26. That notice could not be
    found today, so it's dropped.

Not checked: signing and upload, the Apple Developer and App Store Connect accounts, whether
the name is available, and the watch on a device since 2026-12-20.

## Verdict

**No blockers are left. Ready for internal TestFlight once the accounts are set up. Not yet
ready for App Store review:** the screenshots, metadata, age rating and review notes are still
to do, and risks R1–R5 are open.

B2 is resolved by removing the iPhone's background-audio mode, which kept cues going only some
of the time. The iPhone app now runs in the foreground only, and nothing it declares goes
unused.

| Goal | Ready? | What stands in the way |
|---|---|---|
| Internal TestFlight | Yes, after account setup | The App Store Connect record, archive and upload |
| External TestFlight | No | Beta description and feedback email; Beta App Review |
| App Store | No | Screenshots (A1), metadata (A4), age rating, review notes; risks R1–R5 |

## Status since 2026-12-20

"Now" is as of `b2a7c68`.

| ID | Then | Now |
|---|---|---|
| B1 HealthKit on the watch | Resolved | Unchanged. |
| B2 iPhone background audio | Blocker | **Resolved** (`2935279`). `UIBackgroundModes: audio` is gone. Leaving the app pauses a stretch, stops reps and lets a rest keep time. Passed on an iPhone on 2026-12-22. |
| B3 Privacy policy and support URL | Blocker | **Resolved** (`3ccf49d`, `828142e`). Both pages are live and entered in App Store Connect. The support page was republished 2026-12-22 for B2. |
| C3 Privacy manifest | Recommended | Still recommended; still not required. |
| C4 iPhone landscape at large text | Verify | **Open.** The iOS `ContentView` still has no `ScrollView`. |
| R2 Siri path | Risk | **Narrowed.** "Resume Ticker" now opens the app, so a resumed stretch is heard. M1 and M2 are still unverified. |
| R1, R3–R5, A1, A2, A4 | Risks and assets | **Open.** |
| R7 Foreground-only iPhone app | — | **New**, from B2: a reviewer who locks the phone during reps will see them stop. |
| A5 iPhone Duo screenshots | — | **New**: required from April 2027. |

## Blockers

None.

## Review survivability risks

- [ ] **R1. Thin first screen** (Guideline 4.2). The idle screen shows a symbol, "Exercise
  Timer", "Last Reps: 0" and three buttons. It leaves a large empty area on a large iPhone
  (seen on the iPhone 17 simulator today) and more on iPad. Nothing explains the cadence,
  Hold, the audio-first design, Siri or the watch. Mitigations:
  - review notes (draft below);
  - `SiriTipView` or `ShortcutsLink`;
  - a short "How it works" sheet with privacy and support links;
  - a better iPad layout;
  - screenshots of running states.
- [ ] **R2. Reviewers need a path through audio, the watch and Siri** (Guideline 2.1).
  - A confirming cue after a Siri command can be lost (M1).
  - The interruption is handled twice on 27 (M2).
  - A failed watch runtime start silently returns to idle (L8).
  
  Verify M1 and M2 on devices, and give a test script in the review notes.
- [ ] **R3. Third-party names in metadata** (2.3.7, 5.2.1). Keep "Hybrid Calisthenics" out of
  the name, subtitle and keywords. Mention it in the description only factually, if at all.
- [ ] **R4. Accessibility claims.**
  - Blue button text on the brown background is about 2.3:1 (light) and 2.5:1 (dark), below
    3:1.
  - VoiceOver reads the decorative symbol.
  - iPhone cues are audio-only.
  
  Claim in the Accessibility Nutrition Labels only what holds. Fix the contrast, add
  `.accessibilityHidden(true)` to the symbol, and consider `sensoryFeedback` on iPhone.
- [ ] **R5. Non-English devices** (M3). The device language's voice reads the English cue
  text. Pin an `en-US` voice until the app is localized, and set the primary language to
  English (U.S.).
- [ ] **R7. Foreground-only iPhone app** (Guidelines 2.1, 4.2). A reviewer who locks the
  phone or switches apps during reps will find them stopped, and a rest silent until they come
  back. This is by design and correct under 2.5.4, but it could read as a bug.
  - The draft review notes and `docs/support.md` say so.
  - Keep the store description from implying lock-screen use. The description's "even with
    your wrist down" is about the watch only.
  - Optional: a one-line hint on the iPhone's activity screen, such as "Keep Ticker open".

## Build and configuration

| Item | Status | Note |
|---|---|---|
| Bundle ID / application ID | ✅ | `com.roedesigns.fitness.Ticker`; watch `…Ticker.watchkitapp`, with `WKCompanionAppBundleIdentifier` set. |
| Version / build number | ✅ | `0.2 (1)`, set once in `Config/Project-App.xcconfig`, so every target agrees. Raise the build for each upload; consider `1.0.0` for the first App Store version. Tag each release (`STANDARDS.md`). |
| SDK and toolchain | ✅ | Built with Xcode 27.3 (iOS 27.3 / watchOS 27.3 SDK), above the Xcode 26 / SDK 26 minimum. Deployment targets are iOS 26 and watchOS 26. |
| App icon (all platforms) | ✅ | `Ticker/AppIcon.icon` (Icon Composer) in both apps; no placeholder icon. Source and notes are in `design/app-icon/`. |
| Usage-description strings | ✅ | None needed on either platform, and none declared. |
| Entitlements and capabilities | ✅ | No entitlements on either app. The iPhone app has no background modes (B2). The watch's only one is `physical-therapy`, which `WatchRuntimeHost` uses; wrist-down verified on a watch. |
| Privacy manifest | ⚠️ Recommended | None. No required-reason APIs or third-party SDKs, so not required; a minimal `PrivacyInfo.xcprivacy` (no tracking, no data, no reasons) is cheap. |
| Export compliance key | ✅ | `ITSAppUsesNonExemptEncryption = NO` in the built app's `Info.plist`. |
| Release build / production config | ✅ | `Ticker-Production` archives Release with no warnings; no debug-only code, test endpoints or network access. |
| Platform coverage | ✅ / ⚠️ | iPhone, iPad and the watch launch and work in simulators. Mac ("Designed for iPad") and Apple Vision Pro availability is on by default but untested (`CLAUDE.md`). Untick them in App Store Connect so review can't land there. |
| iPhone landscape at large text | ⚠️ Verify | C4: no `ScrollView` in the iOS `ContentView`. |
| Watch independence | Decide | `WKRunsIndependently` isn't set, so the watch app needs the iPhone app. |

## Store assets

| Item | Status | Note |
|---|---|---|
| Screenshots (each required size) | ❌ | None yet (A1); see the sizes below. Show running states (reps, rest, a hold, paused), not the idle screen. Keep them in `design/store/ios/`. |
| iPhone Duo screenshots | ⚠️ From April 2027 | A5: required from April 2027, optional now. Xcode 27.1+ Device Hub shows the app on iPhone Duo. |
| App Preview | Recommended | A2: the app is about sound; a 15–30 s preview with captions shows it. |
| Description and keywords | ❌ | None in App Store Connect yet (A4). The draft below matches the build. |
| Privacy policy URL | ✅ | `https://www.roedesigns.com/reps-ticker/privacy-policy`, from `docs/privacy-policy.md`. Live, loads signed out, and entered in App Store Connect (2026-12-21). |
| Support URL | ✅ | `https://www.roedesigns.com/reps-ticker/support`, from `docs/support.md`. Live and entered in App Store Connect (2026-12-21). Republished 2026-12-22 with the "Can I lock my iPhone?" answer rewritten for B2. |
| Age rating | To do | Answer the questionnaire, including Shared Location and Dating and Relationships (both "no"). Expect 4+. Required with the first submission, and for every app by 2027-01-12. |
| Category | ✅ | `public.app-category.healthcare-fitness`; match it in App Store Connect. |

**Screenshot sizes (A1):**
- **iPhone**, "Dynamic Island (large display)", 6.9": 1320 × 2868 (iPhone 17 Pro Max
  simulator). If this set is left out, App Store Connect falls back to a 6.5" set
  (1284 × 2778).
  - Apple's page may also require a 6.1" "medium display" set (1206 × 2622, as from the
    iPhone 17 simulator). Confirm in App Store Connect.
- **iPad** 13": 2064 × 2752.
- **Apple Watch:** 416 × 496 (Series 11), the same size in every localization.
- **iPhone Duo**, from April 2027: outer display 1398 × 2034, inner display 2007 × 2853.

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

Before publishing, check the description against the build. "Even with your wrist down" is
verified on a watch. On iPhone, Ticker runs only on screen (R7), and nothing in the
description should suggest otherwise.

## App Store Connect checklist

- [ ] Developer Program membership and agreements for team `D566793B9V`
- [ ] EU Digital Services Act trader status declared
- [x] App IDs `com.roedesigns.fitness.Ticker` and `…Ticker.watchkitapp` registered, HealthKit off on both (confirmed 2026-12-20)
- [ ] App record:
  - a unique name. "Ticker" alone is very likely taken, so reserve something like *Ticker:
    Rep & Stretch Timer* early;
  - primary language English (U.S.);
  - SKU.
- [ ] Category Health & Fitness; content rights (bundled original tones, system voices)
- [ ] Age rating questionnaire, including the 2026 descriptors
- [ ] App Privacy label completed: "Data Not Collected"
- [x] Privacy Policy URL and Support URL entered (2026-12-21)
- [ ] Accessibility Nutrition Labels: optional; claim only what R4 supports
- [ ] Availability: untick Mac and Apple Vision Pro
- [ ] Review notes: draft below
- [ ] What's New text (from `CHANGELOG.md`, `[Unreleased]`)
- [ ] TestFlight: an internal group and "What to Test". External testing needs the beta
  description, feedback email and Beta App Review.

### Draft App Review notes

> Ticker is an audio-first exercise timer. Please test with sound on.
>
> iPhone/iPad: tap **Start** — after a 3-second countdown Ticker speaks each rep number with
> tones at each phase (2 s engage, 1 s pause, 2 s back, 1 s pause). Tap **Rest** for a
> 5-minute rest that announces elapsed time every 30 s. Tap **Hold**, choose 15 seconds, for
> a left/right stretch routine; **Pause**/**Resume** are available during it.
> The screen stays awake while an activity runs. The iPhone and iPad app works only while it
> is on screen: leaving it or locking the device pauses a stretch and stops reps (the count is
> kept as Last Reps), and a rest keeps time. It declares no background modes.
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
3. Lock the iPhone during a hold, reps and a rest. The hold should pause, reps should stop
   with Last Reps kept, and the rest should show the right time when you come back. (Passed
   on one iPhone on 2026-12-22.)
4. Watch: reps, a rest and a stretch with the wrist down, with and without AirPods. Do the
   cues continue with the screen dark? (Passed on one watch on 2026-12-20.)
5. Every Siri phrase, with the app closed and open, on the phone and the watch. Did you hear
   "paused", "resuming" or "N completed" after each (M1, M2)?
6. Anything late, doubled or missing, with the time and device.

## Documentation gaps for release

- No release runbook; `/dev-standards:release` and this file cover it for now.
- `README.md` describes only reps (code review D1); store copy will likely start from it. It
  now links the privacy policy and support page.
- The 0.1 TestFlight build was never tagged. Tag `v0.2.0` when 0.2 is uploaded (`STANDARDS.md`).

## Prioritized actions

1. Reserve the name, create the App Store Connect record, then archive and upload 0.2 (1) for
   internal TestFlight. Both App IDs are registered, with HealthKit off.
2. Run the internal test script, and settle the Siri cue issues (M1, M2).
3. Answer the age rating (before any submission, and by 2027-01-12), App Privacy and EU
   trader questions.
4. Pin the speech voice (R5). Fix the button contrast and hide the decorative symbol (R4). Add
   a `ScrollView` on iOS (C4).
5. Add `SiriTipView` and a "How it works" sheet, improve the iPad layout (R1), and consider a
   "Keep Ticker open" hint on the iPhone's activity screen (R7).
6. Capture screenshots for iPhone, iPad and the watch into `design/store/ios/`. Record an App
   Preview, and finalize the metadata and review notes (A1, A2, A4). Plan iPhone Duo
   screenshots before any submission from April 2027 (A5).
7. Optional: a minimal privacy manifest (C3); decide on `WKRunsIndependently`.
