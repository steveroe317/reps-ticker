//
//  StretchHold.swift
//  Ticker
//

/// How long each side of a stretch is held, in seconds.
enum StretchHold: Int, CaseIterable, Identifiable {
    case fifteen = 15
    case thirty = 30
    case sixty = 60

    var id: Int { rawValue }

    /// Length in seconds.
    var seconds: Int { rawValue }
}
