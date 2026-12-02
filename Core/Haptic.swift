//
//  Haptic.swift
//  Ticker
//

/// The taps the watch plays alongside audio cues. iOS ignores them.
enum Haptic: Equatable {
    /// Get into position: a side is announced.
    case directionUp
    /// A stretch hold starts, or an activity resumes.
    case start
    /// An activity finished on its own.
    case success
    /// An activity was paused.
    case stop
}
