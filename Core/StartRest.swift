//
//  StartRest.swift
//  Ticker
//

import AppIntents

/// Starts a five-minute rest, ending any running reps first.
struct StartRest: AppIntent {
    static let title: LocalizedStringResource = "Start Rest"
    static let description = IntentDescription("Opens Ticker and starts a five-minute rest.")
    static let openAppWhenRun = true

    @Dependency private var session: ActivitySession

    @MainActor
    func perform() async throws -> some IntentResult {
        session.startRest()
        return .result()
    }
}
