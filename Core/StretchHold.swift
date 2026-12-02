//
//  StretchHold.swift
//  Ticker
//

import AppIntents

/// How long each side of a stretch is held, in seconds.
///
/// An `AppEnum`, so Siri phrases can name it: "Hold 30 seconds with Ticker".
enum StretchHold: Int, CaseIterable, Identifiable, AppEnum {
    case fifteen = 15
    case thirty = 30
    case sixty = 60

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hold Length"

    static let caseDisplayRepresentations: [StretchHold: DisplayRepresentation] = [
        .fifteen: "15 seconds",
        .thirty: "30 seconds",
        .sixty: "60 seconds",
    ]

    var id: Int { rawValue }

    /// Length in seconds.
    var seconds: Int { rawValue }
}
