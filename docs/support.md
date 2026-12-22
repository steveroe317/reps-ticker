# Ticker Support

> **Note for maintainers:** this is the source text for the support page that must be
> hosted at a public URL and entered in App Store Connect as the Support URL (Guideline 1.5).
> It is hosted at https://www.roedesigns.com/reps-ticker/support (published 2026-12-21, updated 2026-12-22). Keep
> this file and the hosted page in sync, and keep the answers in step with the app:
> `docs/architecture.md` describes the cadence, cues, and Siri phrases.

Ticker is an exercise timer that counts slow reps, rest periods, and stretch holds out loud,
so you can keep your eyes on your form. It runs on iPhone, iPad, and Apple Watch.

## Contact

Questions, problems or suggestions: `support@roedesigns.com`

Please include your device model (for example iPhone 17 or Apple Watch Series 11) and its iOS,
iPadOS, or watchOS version.

## What you need

- An iPhone or iPad running iOS 26 or later.
- For the watch app: an Apple Watch running watchOS 26 or later, paired with an iPhone that
  has Ticker installed.

## How it works

### Reps

Tap **Start**. After a short countdown, Ticker counts 6-second reps:

- **Engage**: 2 seconds. Ticker speaks the rep number.
- **Pause**: 1 second, with a low tone.
- **Back**: 2 seconds, with a high tone.
- **Pause**: 1 second, with a low tone.

Counting continues until you tap **Stop**. Ticker then says how many reps you completed and
shows the count as **Last Reps**. The cadence suits slow-rep routines such as Hybrid
Calisthenics.

### Rest

Tap **Rest** for a 5-minute rest. Ticker calls out the elapsed time every 30 seconds and says
"rest finished" at the end. You can also tap **Rest** during reps to stop counting and rest.

### Hold

Tap **Hold** and choose 15, 30, or 60 seconds per side. Ticker runs three rounds of a left
hold and a right hold, with a 30-second rest between rounds. It tells you which side is next,
counts down the last three seconds of each hold, and says "stretch finished" at the end.

Tap **Pause** to pause a stretch and **Resume** to carry on. A pause that lasts more than
5 minutes ends the stretch.

## Common questions

### I don't hear anything.

- Turn up the volume. Ticker plays even when the iPhone is set to silent.
- If you use AirPods or other Bluetooth headphones, check that they're connected, or
  disconnect them to use the speaker.
- A phone call or another app playing audio can interrupt Ticker. The next cue plays once it
  ends.

### Why does my music get quieter?

Ticker lowers other audio, such as music or podcasts, while it speaks or plays a tone, then
lets it back up. During reps the cues come every few seconds, so your music stays lowered for
the whole set. During a rest or a hold it comes back up between cues.

### Can I use Siri?

Yes, with no setup. Say:

- "Start Ticker" or "Count reps with Ticker"
- "Rest with Ticker" or "Start Ticker rest"
- "Hold with Ticker" or "Hold 30 seconds with Ticker" (or "Stretch…"). If you don't say how
  long, Siri asks.
- "Pause Ticker", "Resume Ticker" or "Stop Ticker"

The start commands open Ticker. The same actions are in the Shortcuts app.

### Does the watch keep counting with my wrist down?

Yes. Ticker keeps running with your wrist lowered and the screen dark, for up to an hour at a
time. If watchOS ends it after that, Ticker stops as if you had tapped **Stop**.

### Can I lock my iPhone?

Not while an activity runs. On iPhone and iPad, Ticker works only while it's on screen, and it
keeps the screen on so you don't need to touch the phone. If you lock the phone, switch apps,
or answer a call:

- a stretch pauses where it is; tap **Resume** when you're back;
- reps stop, and your count is kept as Last Reps;
- a rest keeps time, but you won't hear its cues until you come back.

On Apple Watch, Ticker keeps going with your wrist down.

### Does Ticker record my workouts or save them to Health?

No. Ticker doesn't save anything, and it doesn't use Apple Health.

## Exercise safety

Ticker is not a medical device and does not provide medical advice. Check with a healthcare
professional before starting a new exercise routine, and stop exercising if you feel pain,
dizziness, or shortness of breath.

## Privacy

Ticker collects no data. It works entirely on your device and has no network access, accounts
or tracking. See the
[privacy policy](https://www.roedesigns.com/reps-ticker/privacy-policy).
