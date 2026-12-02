//
//  PauseActivity.swift
//  Ticker
//

import AppIntents

/// Pauses a running hold. Does nothing for reps or a rest, which can't be paused.
struct PauseActivity: AppIntent {
    static let title: LocalizedStringResource = "Pause Ticker"
    static let description = IntentDescription("Pauses the running hold.")
    static let openAppWhenRun = false

    @Dependency private var session: ActivitySession

    @MainActor
    func perform() async throws -> some IntentResult {
        session.pause()
        return .result()
    }
}
