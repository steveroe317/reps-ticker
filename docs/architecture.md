# Ticker Architecture

## Overview

Ticker is a focused exercise timer built for Hybrid Calisthenics-style 6-second slow reps
(2 s engage / 1 s pause / 2 s return / 1 s pause), with audio cues so the user does not need to
look at the screen. It has an iOS/iPadOS app and a watchOS app that share nearly all their code
through `Core/`.

Rest and stretch timers run alongside reps. See `docs/plans/add-timers.md`.

Toolchain: Swift 6 language mode, iOS 26 and watchOS 26, with MainActor default actor
isolation on both app targets.

---

## Project structure

```
Core/                        Shared by both app targets
  ActivitySession.swift      The one running activity: clock, schedule, cues, hand-off, lifecycle
  Activity.swift             The kinds of activity: reps, rest, stretch
  Schedule.swift             An activity's timeline (lead-in + repeating or one-shot body)
  Schedules.swift            Schedule.reps(leadIn:), .rest(), .stretch(hold:leadIn:)
  StretchHold.swift          Stretch hold lengths: 15, 30, 60 s
  Segment.swift              A span of seconds with a label, detail, and cues
  SegmentResume.swift        How a segment picks up after a pause
  SegmentPosition.swift      Offset / remaining / cycle within a segment
  ScheduleStep.swift         Label, detail, and cues for one second
  Cue.swift, Tone.swift,     What should be heard or felt
    Haptic.swift
  CuePlaying.swift           Protocol for producing cues
  CuePlayer.swift            Produces cues: tones via SoundEffects, speech via Speaker,
                             haptics via WKInterfaceDevice on the watch (ignored on iOS)
  AudioSessionGate.swift     Activates and deactivates the audio session asynchronously; holds
                             sounds until active
  AudioSessionMonitor.swift, Logs what the system does to the audio session and reports
    AudioSessionEvent.swift  interruptions, deactivations, and output changes
  Speaker.swift              Speaks; replaces a speech synthesizer that may be stuck
  SpeechSynthesizing.swift,  Protocol for a synthesizer, its progress events, and the
    SpeechEvent.swift,       AVSpeechSynthesizer behind it
    SystemSpeechSynthesizer.swift
  AudioLogger.swift          Logger.audio
  SoundEffects.swift         Actor holding preloaded AVAudioPlayers, keyed by Tone; plays tones
                             off the main thread
  Audio.swift                AVAudioPlayer.bundledWAV(named:)
  RuntimeHost.swift          Protocol: keep the app running for an activity
  PreviewRuntimeHost.swift   RuntimeHost for SwiftUI previews
  CoreContentView.swift      Idle screen and the switch to ActivityView
  IdleActions.swift          Idle screen's Start, Rest, and Hold buttons
  HoldButton.swift           Hold: asks for 15, 30, or 60 s, then starts a stretch
  ActivityView.swift         Active screen: label, detail, and ActivityActions
  ActivityActions.swift      Pause/Resume during a stretch, Stop, and Rest during reps
  StartCounting.swift        App Intent "Start Reps" (type name kept for existing Shortcuts)
  StartRest.swift            App Intent "Start Rest"
  StartHold.swift            App Intent "Start Hold", with a StretchHold parameter
  PauseActivity.swift        App Intent "Pause Ticker"
  ResumeActivity.swift       App Intent "Resume Ticker"
  StopCounting.swift         App Intent "Stop Ticker": stops any activity (type name kept)
  TickerShortcuts.swift      AppShortcutsProvider: built-in Siri phrases for every intent
Ticker/                      iOS target
  TickerApp.swift            Audio category; owns the ActivitySession
  IOSRuntimeHost.swift       Keeps the screen from auto-locking; 3 s lead-in; no background mode
  ContentView.swift          Text style and background for iOS
Ticker Watch App/            watchOS target
  TickerApp.swift            TickerWatchApp: audio category; owns the session
  WatchRuntimeHost.swift     Holds a WKExtendedRuntimeSession; 5 s lead-in
  ContentView.swift          The watch's root view; scrolls
TickerTests/                 Swift Testing unit tests for schedules and the session
```

---

## How an activity runs

```
TickerApp ──owns──> ActivitySession ──asks──> Schedule        (pure data)
                         │       └──plays──> CuePlaying       (CuePlayer in the app)
                         └──holds──> RuntimeHost              (iOS / watchOS / preview)
Views ──read @Environment(ActivitySession.self)──> activity, label, detail, lastReps
```

- **One session per app.** Each `TickerApp` creates a single `ActivitySession` in `@State` and
  injects it with `.environment`. Views read it and call `startReps()`, `startRest()`,
  `startStretch(hold:)`, `pause()`, `resume()`, and `stop()`; they never
  own or create it, so re-rendering a view can never start or stop an activity.
- **Schedules are data.** A `Schedule` is a lead-in plus a body of `Segment`s. The body either
  repeats until stopped (`.cycle`, used for reps) or plays once and finishes (`.sequence`). The
  session asks `step(at:)` for the label, detail, and cues at each whole second, and
  `completedCycles(at:)` for the rep count. Stop and finish cues are part of the schedule.
- **Time comes from a monotonic clock.** Once the runtime host is ready, a `Task` sleeps until
  each next whole second on `ContinuousClock` and derives the current second from elapsed
  time, so a late wake-up never makes the activity lag. Each second's cues play once at most;
  a late tick skips missed cues rather than playing them late.
- **The model decides when it ends.** `stop()`, a non-repeating schedule reaching its end, a
  pause outlasting its 5-minute limit, or the platform ending the runtime (`onLost`) all go through one teardown that cancels the
  ticker, relinquishes the host, and clears `activity`, which returns the UI to idle. Callbacks
  and ticks from an earlier run are ignored.
- **Starting hands off.** Starting reps while reps run does nothing. Any other start ends the
  running activity as if stopped (reps record Last Reps and say "N completed"; rest and
  stretch are silent) and starts the new one from its beginning, with its first cue queued behind. The
  runtime host is held across a hand-off, not relinquished and acquired again; a hand-off
  before the host is ready just waits for it.
- **Intents call the session directly.** Each `TickerApp` registers its session with
  `AppDependencyManager`, and every intent reads it with `@Dependency`, so an intent works
  even when it launches the app before any view exists. Starting reps, a rest, or a hold opens
  the app (`openAppWhenRun`), because the watch can only start its extended runtime session
  while the app is active. Resume opens the app too, because the iPhone app can't run in the
  background; pause and stop run in the background. Intents return no
  dialog: the app's own cues are the feedback, and hand-offs follow the same rules as the
  buttons. `TickerShortcuts` gives Siri built-in phrases:

  | Intent | Phrases |
  |---|---|
  | Start Reps | "Start Ticker", "Count reps with Ticker" |
  | Start Rest | "Rest with Ticker", "Start Ticker rest" |
  | Start Hold | "Hold with Ticker", "Hold 30 seconds with Ticker", "Stretch with Ticker", "Stretch 30 seconds with Ticker" (Siri asks for the length if it's left out) |
  | Pause / Resume | "Pause Ticker", "Resume Ticker" |
  | Stop | "Stop Ticker" |
- **Leaving the app (iOS).** The iPhone and iPad app runs only while it's on screen. When the
  scene phase reaches `.background` (another app, the Home Screen, a lock, an answered call),
  `TickerApp` calls `ActivitySession.appDidEnterBackground()`: a stretch pauses where it is,
  reps stop as if Stop were tapped (Last Reps recorded), and a rest keeps real time, so when
  the app runs again it shows the right elapsed time or finishes, skipping missed cues.
  `.inactive` (Control Center, a call banner) changes nothing. The watch doesn't call it.

### Rep schedule

`Schedule.reps(leadIn:)`:

| Second         | Label            | Cue                                  |
|----------------|------------------|--------------------------------------|
| 0 … leadIn − 1 | "Ready N" … "Ready 1" | "ready" at the first second     |
| +0, +1         | "Engage"         | the upcoming rep number, spoken, at +0 |
| +2             | "Pause"          | low tone (A3, 220 Hz)                |
| +3, +4         | "Back"           | high tone (A4, 440 Hz) at +3         |
| +5             | "Pause"          | low tone                             |

The 6-second body repeats; each completed pass is one rep, shown as the detail "Reps: N".
Stopping speaks "N completed" when N > 0 and records N as Last Reps.

### Rest schedule

`Schedule.rest()` is one 5:00 segment labeled "Rest", with no lead-in. Its detail is the
elapsed time ("1:30"). It speaks "rest" at 0:00 and the elapsed time every 30 s ("thirty
seconds", "one minute", "one minute thirty", … "four minutes thirty"), then "rest finished"
at 5:00 and returns to idle by itself. Stopping it is silent. The idle screen and the reps
screen both have a Rest button. It ends with a success haptic on the watch.

### Stretch schedule

`Schedule.stretch(hold:leadIn:)` is three rounds of Ready · Left N · Ready · Right N, with a
30 s rest between rounds and none after the third. N is 15, 30, or 60 s, chosen from the
dialog the idle screen's Hold button opens; nothing is remembered. The first Ready lasts the
platform lead-in, the others 3 s. Labels count down ("Ready 3", "Left 42", "Rest 30"); the
detail is "Round 2 of 3".

| Moment | Cue |
|---|---|
| Ready starts | "left" / "right", `.directionUp` haptic |
| Hold starts | high tone, `.start` haptic |
| Halfway through a 60 s hold | "thirty seconds" |
| Last 3 s of a hold | "three", "two", "one" |
| Rest starts | "rest" |
| End | "stretch finished", `.success` haptic |

Totals: 2:48, 4:18, 7:18 (2 s longer on the watch). Stopping is silent. Reps have no haptics.

**Pause and resume** (stretch only). Pause cancels the clock, shows "Paused" with the place on
the second line ("Left 7 · Round 2 of 3"), and plays "paused" with a `.stop` tap. The runtime
stays held, so the watch stays live wrist-down and the iPhone stays awake; a pause longer than
5 minutes stops the stretch silently. Resume plays "resuming" with a `.start` tap and runs
`schedule.resuming(at:)`, a new one-shot schedule built from each segment's `SegmentResume`:
a hold gets a fresh Ready 3 (side spoken again) and then continues at the paused second with
the hold-start tone; a Ready countdown restarts; a rest continues in place. A resumed schedule
can be paused again the same way.

---

## Platform differences

| | iOS / iPadOS | watchOS |
|---|---|---|
| Runtime | Foreground only: no background mode. `IOSRuntimeHost` disables auto-lock for the activity; leaving the app pauses a stretch and stops reps | `WatchRuntimeHost` holds a `WKExtendedRuntimeSession` (`physical-therapy` background mode) for the whole activity |
| Lead-in | 3 s | 5 s, giving the speech synthesizer time to start |
| Timing starts | immediately | when the extended runtime session starts; the first second's label and "ready" are shown and spoken at once |
| Audio category | `.playback`, `.duckOthers` | `.playback`, `.duckOthers` |
| Audio activation | `activate(options:)` on iOS 27+; `setActive(true)` on another thread on iOS 26 | `activate(options:)` |
| Audio deactivation | `deactivate(options: .notifyOthersOnDeactivation)` on iOS 27+; `setActive(false, options: .notifyOthersOnDeactivation)` on another thread on iOS 26 | `deactivate(options:)` on watchOS 27+; `setActive(false, …)` on another thread on watchOS 26 |
| Fonts | `.largeTitle` text; 90 pt symbol; brown background | default (`.body`) text; 36 pt symbol |

**Audio activation never blocks the main thread.** `setActive(true)` is synchronous, and so is
the implicit activation `AVAudioPlayer.play()` and `AVSpeechSynthesizer.speak(_:)` perform on an
inactive session; Xcode flags both as hang risks. Instead, each `TickerApp` sets the category
at launch, and `CuePlayer` sends tones and speech through an `AudioSessionGate`: they play at
once while the session is active, and otherwise wait, in order, for an asynchronous activation.
An interruption (Siri, a call), a media-services reset, or a deactivation by the system (reported
on iOS and watchOS 27+) marks the session inactive, so the next cue reactivates it first. A failed activation drops the waiting sounds rather than
activating synchronously, and the next cue retries. Haptics skip the gate. Tones play on the
`SoundEffects` actor rather than the main thread: once the session has been deactivated,
`AVAudioPlayer.play()` still calls into it synchronously, even after the gate has reactivated
it.

**A stuck speech synthesizer is replaced.** `AVSpeechSynthesizer` queues utterances, so one that
never finishes silences every later one, while tones, which restart their player each time, carry
on. `Speaker` replaces its synthesizer, and drops what it had not finished, when:

- the session is lost (the cases above);
- a device such as AirPods connects or disconnects: speech less than 2 s old is spoken again;
- the synthesizer neither starts nor ends an utterance for 8 s while it has any.

Route changes, interruptions, system deactivations, and speech starts and ends are logged at
notice level in the "audio" category.

**Other audio is lowered only while cues are near.** With `.duckOthers`, music and podcasts
keep playing but are lowered whenever Ticker's audio session is active, so the session is not
activated at launch and is deactivated in quiet stretches. `ActivitySession` looks ahead in the
schedule (`secondsUntilNextSound(after:within:)`) after each second:

- no tone or speech within `audioQuietTime` (6 s): `releaseAudio()`;
- one within `audioLeadTime` (2 s): `prepareAudio()`;
- in between: nothing, so a Ready countdown never lets the audio up for a moment.

Starting or resuming an activity prepares audio; pausing, stopping, and finishing release it.
`CuePlayer.releaseAudio()` waits until speech and tones have finished, and the gate has no
work waiting, then deactivates with `.notifyOthersOnDeactivation`; `prepareAudio()` cancels a
waiting release and activates. The wait is limited to 10 s, so stuck sound can't keep other
audio lowered. So reps keep other audio lowered for the whole set, while a rest
and a stretch hold let it back up between cues. A failed deactivation is logged and leaves the
session active.

If watchOS ends the extended runtime session early, the session stops the activity as if the
user had pressed Stop.

The iPhone app has no `UIBackgroundModes: audio` (removed 2026-12-21). That mode keeps an app
running only while it plays sound, and Ticker's cues have silent gaps, so iOS suspended it:
always in rests and holds, now and then between rep cues. Filling the gaps with silent audio
would misuse the mode (App Review guideline 2.5.4), and an `HKWorkoutSession` needs real
workout tracking, which Ticker doesn't do. So activities run in the foreground; see "Leaving
the app (iOS)".

Check speech timing on the watch without Xcode's debugger (uncheck Debug executable in the
scheme, or use a profiling build). With it attached, the first speech after launch can come
many seconds late and some labels are skipped while the speech frameworks load.

The watch app has no HealthKit entitlement, Health usage strings, `workout-processing` mode
or `UIBackgroundModes: audio` (removed 2026-12-20). They were added before the extended runtime
session and did nothing: `workout-processing` applies only to an `HKWorkoutSession`, which the
app doesn't start, and speech plays because the session keeps the app running.
`physical-therapy` is the only background mode the watch needs; with it alone, cues keep
playing on a watch with the wrist down and the screen dark (checked 2026-12-20).

Both platforms use text styles, so the UI follows Dynamic Type. The idle screen's buttons sit
in a row where they fit and stack where they don't (the watch, large text sizes); `Menu` is
unavailable on watchOS, so Hold uses a confirmation dialog on both.

---

## Persistence

None. Last Reps lives in the session for the life of the process.

---

## Tests

`TickerTests` (Swift Testing) covers the rep schedule second by second against the original
cadence, the rest and stretch schedules' lengths, labels, details, and cues, resuming after a pause, `Schedule` sequencing and
positions, and `ActivitySession`'s start, stop, skip, hand-off, finish, lost-runtime, and
stale-callback, and pause/resume behavior using a fake host and a recording cue player. One
test runs the real clock for 3.5 s. The UI test targets and the watch test target are still
Xcode templates.
