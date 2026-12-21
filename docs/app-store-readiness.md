# App Store Readiness — 2026-12-09

Readiness of Ticker (iOS/iPadOS app with an embedded watchOS app) at `64d91c7` for
TestFlight beta testing and App Store review. Covers:

- compliance blockers;
- how well the app would survive App Review;
- build configuration;
- store assets;
- App Store Connect setup.

It builds on the code review of the same date (`docs/code-reviews/2026-12-09.md`), which
covers code quality. IDs from that review (M1, M3, …) are referenced here rather than
repeated.

## How this was checked

- Read every source file, plist, entitlement, asset catalog, scheme, and build setting.
- Built Debug for the iOS and watchOS Simulators, and an **unsigned Release build for iOS
  devices**. All succeed with no compiler warnings. The Release `.app` is 4.8 MB, with the
  watch app embedded.
- Ran the 103 unit tests: all pass.
- Ran the app on iPhone 17 Pro, iPad Pro 13-inch, and Apple Watch Series 11 (46 mm)
  simulators, including Dark Mode at the largest accessibility text size.
- Scanned the built binary for "required reason" API symbols: none found.
- Computed the text contrast of the iOS colors.

Not checked: anything on a physical device, signing and upload (no archive was uploaded), the
Apple Developer and App Store Connect accounts, and whether the name "Ticker" is free on the
App Store.

---

## Verdict

| Goal | Ready? | What stands in the way |
|---|---|---|
| **Internal TestFlight** (up to 100 team members, no Beta App Review) | **Nearly.** Nothing in the code blocks it. | Account setup only: register the App IDs, create the App Store Connect record, archive and upload, and answer export compliance (or add the plist key, C2). It's worth fixing B1 first anyway, since testers will see the next build. |
| **External TestFlight** (Beta App Review) | **No** | B1, B2, and B3. Test information in App Store Connect: beta description, feedback email, privacy policy URL. |
| **App Store submission** | **No** | B1–B4. Name availability (S1). Screenshots for three device classes. All required metadata. Review notes. Plus the review risks R1–R3. |

There is no account system, no in-app purchase, no network access, no data collection, and no
third-party code. That removes most common reasons for rejection. What's left is a short,
concrete list.

---

## Blockers

These must be fixed before any build goes to Beta App Review or App Review.

### B1. The watch app declares HealthKit and `workout-processing` but uses neither (Guidelines 2.5.1, 2.5.4, 5.1.1)

The built watch `Info.plist` contains:

- `com.apple.developer.healthkit` (from `Ticker Watch App/Ticker Watch App.entitlements`);
- `NSHealthShareUsageDescription` and `NSHealthUpdateUsageDescription`, both reading *"The
  RepsTicker app uses Apple Health entitlements to play audio in the background…"*;
- `WKBackgroundModes: physical-therapy, workout-processing`;
- `UIBackgroundModes: audio`.

No HealthKit API is called, and no `HKWorkoutSession` is started. The watch's runtime comes
from a `WKExtendedRuntimeSession` (`physical-therapy`), which is a legitimate fit for
stretching and strength exercises.

Why it matters:

- App Review rejects apps that include HealthKit without using it.
- Background modes have to be used for their stated purpose.
- The usage strings describe something the app doesn't do, and they name a different app.
  Purpose strings must accurately describe the use.
- A HealthKit capability also makes App Store Connect and review treat the app as handling
  health data (5.1.3).

**Fix:** delete the entitlements file (or its HealthKit keys), both `NSHealth…` strings,
`workout-processing`, and the watch's `UIBackgroundModes: audio`. Turn HealthKit off on the
watch App ID. Then confirm on a watch that cues keep playing wrist-down with
`physical-therapy` alone. Record the decision in `docs/architecture.md`, which currently
calls this "unresolved".

### B2. iPhone background audio: show it works, or drop it (Guideline 2.5.4)

`Ticker/Info.plist` declares `UIBackgroundModes: audio`. Reviewers test this, usually by
starting the app, locking the phone, and listening. A common rejection reads: *"Your app
declares support for audio in the UIBackgroundModes key… but we were unable to play any
audible content when the app was running in the background."*

The project's own docs say a lock can stop it. `IOSRuntimeHost` says "a manual lock can
still suspend the app", and the architecture doc says "a manual lock still can". Since
`64d91c7`, the audio session is also deactivated in every quiet stretch (code review M4).
What happens:

- **Reps** keep the session active and play a sound every one to three seconds. They may
  keep running while locked. This is unverified.
- **Rest** and long **holds** go silent for 6–25 s with the session deactivated. iOS will
  likely suspend the app, and later cues are skipped when it wakes.

**Fix:** on an iPhone, start reps, lock the phone, and listen for two minutes. Do the same
with a rest and a 60 s hold. Then choose one:

- *Reps survive the lock:* keep the mode, and say in the review notes exactly how to hear it
  ("Start, lock the phone, counting continues"). Document that rests and holds expect the
  screen on.
- *Nothing survives:* remove `UIBackgroundModes: audio`. The design already keeps the
  screen awake (`isIdleTimerDisabled`), so the app works in the foreground. A declared mode
  that doesn't work is the worse position at review.

### B3. No privacy policy or support URL (Guideline 5.1.1(i), App Store Connect required fields)

Every app needs a **Privacy Policy URL** in App Store Connect, and App Store Connect also
asks for one for external TestFlight. Every version needs a **Support URL**. Neither exists,
and the repo has no draft.

The policy can be very short, because Ticker collects nothing:

- no network calls;
- no analytics;
- no stored personal data (Last Reps lives in memory only);
- `os.Logger` messages stay on the device.

**Fix:** publish a one-page privacy policy ("Ticker does not collect, store, or share any
personal data…") and a support page with a contact email. Any static page works. Keep the
source in `docs/` so it stays in sync. Optionally, link both from inside the app (see R1).

### B4. The app icon may be built from an SF Symbol (SF Symbols license)

The icon (`Ticker Icon.png`, shared by both targets) shows a figure drawn in the SF Symbols
`figure.*` style: a round head and capsule-shaped limbs on a green field with a blue hexagon.
The SF Symbols license **forbids using symbols, or confusingly similar glyphs, in app icons
and logos**. The app already uses `figure.core.training` on screen, which is allowed. The
icon is not.

**Fix:** check the source (`design/app-icon/ticker-icon.pxd`). If the figure was taken or traced from
an SF Symbol, redraw it. If it is original, nothing to do. Either way, while the icon is
being touched, see A3.

---

## Review survivability risks

These are not certain rejections, but each is a plausible reason for one, or for a "Guideline
2.1 — information needed" reply that costs a review cycle.

### R1. The app looks thin on first open (Guideline 4.2 Minimum Functionality)

The first screen is a symbol, "Exercise Timer", "Last Reps: 0", and three buttons (Start,
Rest, Hold) on a brown background. On a 13-inch iPad it is a small cluster in a large empty
space. Nothing explains:

- the 2-1-2-1 rep cadence;
- what "Hold" does;
- that the app is meant to be **heard** rather than watched;
- that Siri and the watch app exist.

Reviewers judge in a few minutes, and a simple timer with an unexplained screen draws 4.2
rejections. The real depth isn't visible: spoken counting, three routines, a watch app with
wrist-down runtime, haptics, Siri phrases, and ducking of music.

Mitigations, cheapest first:

1. **Review notes** that describe the features and how to test each one (draft below).
2. **Show Siri in the app.** `SiriTipView` and `ShortcutsLink` are SwiftUI views made for
   this. They make the App Shortcuts discoverable and show a reviewer there is more.
3. **A short "How it works" or About sheet:** the cadence, the three routines, the Siri
   phrases, and links to the privacy policy and support page.
4. **Use the space on iPad:** larger type for the label, or a two-column layout.
5. Screenshots and a preview that show the app *running* (A1, A2).

### R2. Reviewers need a path through audio, the watch, and Siri (Guideline 2.1)

Reviewers will try the watch app (it is embedded, so it's in scope) and Siri phrases (they
are declared as App Shortcuts). Three known issues can make a feature look broken during
review:

- **Code review M1 and M2:** after Siri interrupts the session, the confirming cue
  ("paused", "N completed") can be lost, and on iOS/watchOS 27 the interruption is handled
  twice. A reviewer saying "Pause Ticker" and hearing nothing will report it as broken.
- **Watch start:** the watch's extended runtime session starts only while the app is
  frontmost. If it fails, the activity silently returns to idle (code review L8).
- **Background:** see B2.

**Fix:** verify M1 and M2 on devices before submitting, and fix them if they reproduce. Put
a step-by-step test script in the review notes.

### R3. Third-party names in metadata (Guidelines 2.3.7, 5.2.1)

The README says the app was made for the *Hybrid Calisthenics* routine and links to its site.
The app itself contains no third-party names, which is good. Don't put "Hybrid Calisthenics"
in the store **name, subtitle, or keywords**: that is trademark keyword-stuffing (2.3.7). In
the description, mention it only factually, with no suggestion of endorsement, or leave it
out. If the program's owner endorses the app, get that in writing before saying so.

### R4. Accessibility claims and gaps

App Store Connect now has **Accessibility Nutrition Labels**: per-device claims about
VoiceOver, Larger Text, Dark Interface, Sufficient Contrast, and more. They are optional, but
anything you claim must hold up. Measured:

| Feature | Status |
|---|---|
| Larger Text | ✅ Lays out at the largest accessibility size on iPhone. Buttons stack. |
| Dark Interface | ✅ Works. The brown background darkens, and text turns white. |
| Sufficient Contrast | ❌ Blue button text on the brown background is about **2.3:1** (light) and **2.5:1** (dark). That is below even the 3:1 minimum for large text. Black and white body text is fine (12:1 and 9:1). |
| VoiceOver | ⚠️ Usable (plain buttons and text), but the decorative symbol is read aloud, and spoken cues compete with VoiceOver speech. Not tested on a device. |
| Audio-only cues | ⚠️ On iPhone, the cues are *only* audio. The watch has haptics, but the phone has none. A deaf or hard-of-hearing user has only the on-screen label. Consider `sensoryFeedback` on iPhone for the same cue moments. |

**Fix:** give the buttons a tint with enough contrast against the background (or drop the
brown tint). Hide the symbol from VoiceOver (`.accessibilityHidden(true)`). Claim only what
holds.

### R5. Non-English devices (code review M3)

Spoken cues are English text read by the **device language's** voice. Reviewers usually use
English devices, but any tester or reviewer on another language hears garbled speech. Pin an
`en-US` voice until the app is localized. Set the App Store Connect primary language to
English (U.S.), and don't list other localizations.

---

## Build and configuration

| Item | Status | Notes |
|---|---|---|
| Release build | ✅ | Compiles with no warnings. The archive action uses Release in both schemes. |
| Version and build | ✅ / ⚠️ | `MARKETING_VERSION 0.2`, `CURRENT_PROJECT_VERSION 1` in both app targets. They must match, and they do. Each upload needs a higher build number, and nothing increments it automatically (consider `agvtool` or Xcode Cloud's build number). Use `1.0` for the first App Store version. |
| Watch app embedded | ✅ | "Embed Watch Content" phase; `WKCompanionAppBundleIdentifier` is set; `WKApplication = true`. |
| Watch runs without the iPhone app | Decide | `WKRunsIndependently` is not set, so the watch app requires the iPhone app. That fits the current design. Make it a deliberate choice, because it also controls how the app is listed in the watch App Store. |
| Signing | ✅ / ⚠️ | Both apps use automatic signing with team `D566793B9V`, which is fine for archiving. The test targets use team `UU7QAR4ZXB` and `com.roedesigns.scanners.*` bundle IDs, which are template leftovers. They don't ship, but make the targets consistent. |
| **C1** Entitlements | ❌ | See B1. |
| **C2** Export compliance | ⚠️ | `ITSAppUsesNonExemptEncryption` is missing, so App Store Connect asks on every build. The app uses no encryption of its own, so add `ITSAppUsesNonExemptEncryption = NO` to both apps' Info (as an `INFOPLIST_KEY_…` build setting or in the plist). |
| **C3** Privacy manifest | ⚠️ Recommended | There is no `PrivacyInfo.xcprivacy`. The binary references no required-reason APIs (no `UserDefaults`, file timestamps, boot time, or disk space), so a manifest isn't required today, and the upload won't be flagged ITMS-91053. A minimal manifest (`NSPrivacyTracking = false`, no collected data, no API reasons) costs nothing. It is the first place to update if `UserDefaults` is ever added, for example to keep Last Reps. |
| Orientations | ✅ | iPhone: portrait and both landscapes. iPad: all four, which iPad multitasking needs. Multiple windows are on for iPad; they share the one session, which is correct. |
| **C4** iPhone landscape at large text | ⚠️ Verify | The iOS `ContentView` has no `ScrollView` (the watch's has one). At large accessibility sizes in landscape, the idle stack is taller than the screen and may be clipped. Wrap it in a `ScrollView`, or check in the simulator. |
| Deployment targets | Note | iOS 26 and watchOS 26 only. Fine for a beta. It limits reach at launch to devices on 26. |
| Launch screen | ✅ | Generated (`UILaunchScreen`). |
| Category | ✅ | `public.app-category.healthcare-fitness`. Match it in App Store Connect. |
| Third-party code | ✅ | None. No SDK privacy manifests or signatures needed. |
| Repo hygiene | ⚠️ | `xcuserdata` is tracked despite `.gitignore`. Remove it before setting up Xcode Cloud or sharing the repo. |

---

## Store assets

### A1. Screenshots: none exist

Required sets for this app, all 1 to 10 images:

| Device class | Accepted size (portrait) | Simulator to capture with |
|---|---|---|
| iPhone 6.9" | 1320 × 2868 (or 1290 × 2796) | iPhone 17 Pro Max |
| iPad 13" | 2064 × 2752 (or 2048 × 2732) | iPad Pro 13-inch (M5). The capture made for this report was 2064 × 2752. |
| Apple Watch | e.g. 416 × 496 (Series 11 46 mm) or 422 × 514 (Ultra) | Apple Watch Series 11 (46 mm). The capture was 416 × 496. |

Screenshots must show the app in use (2.3.3). The idle screen is the weakest possible frame.
Capture the running states instead:

1. Reps: "Engage" with "Reps: 7".
2. Rest: "Rest" with "1:30".
3. Stretch: "Left 42" with "Round 2 of 3".
4. The hold-length picker.
5. Paused: "Paused" with "Left 7 · Round 2 of 3".
6. The same states on the watch.

A caption on each frame can carry what a still image can't show: "Counts out loud",
"Works wrist-down on Apple Watch", "Hey Siri, start Ticker".

Previews already have the reps, rest, stretch, and paused states (`ActivityView.swift`), so
they're a quick way to stage these. A small debug launch argument that starts a given state
would make simulator captures repeatable.

### A2. App Preview video (recommended)

The app's main feature is audio, and a screenshot can't show it. A 15–30 s App Preview with
sound, showing a rep set with spoken counts and a watch hold with haptics, sells it better
than any still. Add captions, since previews often autoplay muted.

### A3. App icon

- ✅ A single 1024 × 1024 opaque PNG for each platform, as required.
- See **B4** about the figure.
- iOS 26 shows icons in dark, tinted, and clear styles. A flat PNG is accepted, but the
  system generates those variants itself. Building the icon in **Icon Composer** gives
  control over them.
- watchOS masks the icon to a circle. The hexagon's left and right edges come close to the
  mask, so check it at small sizes on the watch home screen.
- The icon's figure doesn't match the in-app `figure.core.training` symbol. That is fine,
  but match them if the icon is redrawn.

### A4. Metadata: none drafted

Nothing exists yet for name, subtitle, description, keywords, or promotional text. A
starting point, with no trademarks and with every claim true of the current build:

- **Name** (30 characters max, must be unique; see S1): *Ticker: Rep & Stretch Timer*
- **Subtitle** (30 max): *Slow reps, rests, and holds*
- **Promotional text:** *Keep your eyes on your form. Ticker counts every rep out loud.*
- **Description (draft):**
  > Ticker counts slow, controlled reps out loud so you never have to look at a screen.
  > Each 6-second rep follows a steady cadence — 2 seconds engage, 1 second pause,
  > 2 seconds return, 1 second pause — with a spoken rep number and tones at every change.
  >
  > • Reps: counted until you stop, with your total announced at the end.
  > • Rest: a 5-minute rest timer that calls out the time every 30 seconds.
  > • Hold: a two-sided stretch routine — three rounds of left and right holds of 15, 30,
  >   or 60 seconds, with a countdown at the end of each hold. Pause and resume any time.
  > • Apple Watch: runs on your wrist with taps and spoken cues, even with your wrist down.
  > • Siri: "Start Ticker", "Rest with Ticker", "Hold 30 seconds with Ticker",
  >   "Pause Ticker", "Stop Ticker".
  > • Plays nicely with your music: other audio is lowered only while Ticker is speaking.
  >
  > Ticker collects no data. No account, no ads, no tracking.
- **Keywords** (100 characters max, comma-separated, no spaces needed): *rep counter,
  calisthenics,slow reps,interval,stretch timer,workout,cadence,tempo,bodyweight,rest timer*.
  Don't repeat words from the name, and use no trademarks.

Before publishing, check that the description still matches the build: the music ducking
behavior (B2 and M4) and "wrist down" on the watch (B1) both depend on the fixes above.

---

## App Store Connect checklist

| Area | Item | Status |
|---|---|---|
| Account | Apple Developer Program membership for team `D566793B9V`; agreements accepted in App Store Connect | Check |
| Account | **EU Digital Services Act trader status** declared. It is required to distribute in the EU. If you are a trader, your address and phone number are shown publicly. | To do |
| Identifiers | Explicit App IDs `com.roedesigns.fitness.Ticker` and `…Ticker.watchkitapp` registered, with HealthKit **off** (B1) | To do or check |
| S1 | **App name** is unique on the store. "Ticker" alone is very likely taken. Reserve a name such as *Ticker: Rep & Stretch Timer* when you create the record. The home-screen name can stay "Ticker" (`CFBundleDisplayName`). | To do, early |
| App record | Primary language English (U.S.); bundle ID; SKU (any internal string) | To do |
| App Information | Category: Health & Fitness (secondary optional). Content rights: no third-party content (the tones are bundled originals; speech uses system voices). | To do |
| App Information | **Age rating** questionnaire, using the updated tiers. Expect 4+. | To do |
| App Privacy | Privacy Policy URL (B3). Data collection: **"Data Not Collected"**. | To do |
| App Privacy | Accessibility Nutrition Labels: optional; claim only what R4 supports | Optional |
| Pricing and Availability | Price (free?) and countries | Decide |
| TestFlight, internal | Internal group; "What to Test" notes (below); builds expire after 90 days | To do |
| TestFlight, external | Beta App Description, feedback email, contact details, Privacy Policy URL; the first build goes through Beta App Review | Later |
| Version | iPhone, iPad, and watch screenshots (A1); description, keywords, and promotional text (A4); Support URL (B3); copyright line | To do |
| App Review information | Contact name, phone, and email; "Sign-in required" off; notes (below) | To do |
| Export compliance | Answered per build, or `ITSAppUsesNonExemptEncryption = NO` (C2) | To do |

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

1. Rep sets with music playing: is the music lowered for the set and back up after
   "N completed"?
2. Rest and 60 s holds: does the music come back up between announcements, and are the cues
   on time?
3. Lock the iPhone during reps, then during a rest. Note exactly what you hear (B2).
4. Watch: reps and a stretch with the wrist down, with and without AirPods. Disconnect and
   reconnect the AirPods mid-set.
5. Every Siri phrase, with the app closed and with it open, on both phone and watch. Did you
   hear "paused", "resuming", or "N completed" after each (M1, M2)?
6. Anything that sounded late, doubled, or missing. Include the time and device. Logs in the
   "audio" category in Console help.

---

## Documentation gaps for release

- **No release runbook:** how to bump versions, archive, upload, and which App Store Connect
  fields to fill. This file can serve until one exists.
- **No privacy policy or support page source** (B3).
- `README.md` describes only reps (code review D1), and App Store copy will likely start from
  it.
- `docs/architecture.md` lists HealthKit and `workout-processing` as "unresolved" (B1), and
  says only a manual lock suspends the iPhone app (B2). Update both once decided.

---

## Prioritized actions

| # | Action | Unblocks |
|---|---|---|
| 1 | Remove HealthKit, the `NSHealth…` strings, `workout-processing`, and the watch audio mode; verify wrist-down on a watch (B1) | Everything past internal TestFlight |
| 2 | Add `ITSAppUsesNonExemptEncryption = NO` (C2); register App IDs; reserve the name (S1); create the record; archive and upload 0.2 (1) | **Internal TestFlight** |
| 3 | Run the internal test script; settle background audio (B2) and the Siri cue issues (M1, M2) | External TestFlight, review |
| 4 | Publish the privacy policy and support page (B3); answer the age rating, App Privacy, and EU trader questions | External TestFlight |
| 5 | Confirm or redraw the icon figure (B4) | App Store |
| 6 | Pin the speech voice (R5); fix button contrast; hide the decorative symbol from VoiceOver (R4); add a `ScrollView` on iOS (C4) | Quality, review |
| 7 | Add `SiriTipView` and a "How it works" sheet with privacy and support links; improve the iPad layout (R1) | Review survivability |
| 8 | Capture screenshots for iPhone 6.9", iPad 13", and Watch; record an App Preview; finalize the metadata and review notes (A1, A2, A4) | App Store |
| 9 | Optional: privacy manifest (C3); Icon Composer icon (A3); tidy test target signing and `xcuserdata` | Hygiene |
