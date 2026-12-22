# Changelog

All notable changes to Ticker are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions
follow [Semantic Versioning](https://semver.org).

## [Unreleased]

Version 0.2, not yet released.

### Added
- Rest timer, with hand-off from reps to rest and back.
- Hold button for a two-sided stretch routine (15, 30 or 60 s per side), with pause and resume.
- Siri phrases for every activity, plus pause and resume.
- A spoken message when an activity completes.

### Changed
- Activities run from schedules: reps, rest and stretch share one session that drives the
  clock, cues and hand-off.
- Other audio is lowered only while a cue plays, not for the whole activity.
- The audio session starts without blocking the main thread.
- The watch waits longer before counting, so speech has time to start.
- New app icon made in Icon Composer, with Liquid Glass and dark, clear and tinted
  appearances on iPhone, iPad and Apple Watch.
- Requires iOS 26 and watchOS 26; built in the Swift 6 language mode.
- The project follows dev-standards (standards files, `Config/` xcconfigs, `design/`, `LICENSE`).
- On iPhone and iPad, Ticker runs while it's on screen. Leaving it or locking the phone pauses a
  stretch and stops reps; a rest keeps time. "Resume Ticker" opens the app.

### Removed
- The watch app no longer asks for HealthKit or declares background modes it doesn't use.
- The iPhone app's background audio mode, which kept cues going only some of the time.

### Fixed
- Speech recovers after an interruption (Siri, a call, a media-services reset) or a change
  of audio output.

## [0.1] — 2025-02-14

TestFlight beta. Dated by the version bump that followed it; the upload date wasn't recorded.

### Added
- Counts 6-second reps (2 s engage, 1 s pause, 2 s return, 1 s pause) with spoken cues and tones.
- Three-second countdown before counting starts.
- Audio to Bluetooth earbuds.
- iPhone, iPad and Apple Watch apps; the watch keeps counting in an extended runtime session.
- App Intents to start and stop the rep counter.
