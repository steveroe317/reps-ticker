//
//  StartHold.swift
//  Ticker
//

import AppIntents

/// Starts the two-sided stretch routine with a given hold length, as the Hold button does.
struct StartHold: AppIntent {
    static let title: LocalizedStringResource = "Start Hold"
    static let description = IntentDescription(
        "Opens Ticker and starts three rounds of left and right stretch holds."
    )
    static let openAppWhenRun = true

    @Parameter(
        title: "Hold Length",
        requestValueDialog: "How long should each side be held?"
    )
    var hold: StretchHold

    @Dependency private var session: ActivitySession

    @MainActor
    func perform() async throws -> some IntentResult {
        session.startStretch(hold: hold)
        return .result()
    }
}
