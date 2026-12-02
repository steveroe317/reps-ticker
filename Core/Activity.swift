//
//  Activity.swift
//  Ticker
//

/// The kinds of activity the app can run.
enum Activity: Equatable {
    /// Six-second reps, counted until stopped.
    case reps
    /// A rest between sets, up to 5 minutes.
    case rest
    /// A two-sided stretch routine: three rounds of left and right holds.
    case stretch
}
