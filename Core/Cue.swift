//
//  Cue.swift
//  Ticker
//

/// Something the user hears or feels at a point in an activity.
///
/// Schedules declare cues; `CuePlayer` decides how to produce them.
enum Cue: Equatable {
    /// Plays a short tone.
    case tone(Tone)
    /// Speaks a short phrase.
    case speak(String)
    /// Taps the wrist on the watch; nothing on iOS.
    case haptic(Haptic)
}
