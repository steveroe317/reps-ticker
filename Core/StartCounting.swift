//
//  StartCounting.swift
//  Ticker
//
//  Created by Steve Roe on 11/1/24.
//

import AppIntents

/// Starts counting reps. Does nothing if reps are already running.
///
/// The type name predates the title and is kept so existing Shortcuts keep working. Opens the
/// app, because the watch can only start its extended runtime session while the app is active.
struct StartCounting: AppIntent {
    static let title: LocalizedStringResource = "Start Reps"
    static let description = IntentDescription("Opens Ticker and starts counting reps.")
    static let openAppWhenRun = true

    @Dependency private var session: ActivitySession

    @MainActor
    func perform() async throws -> some IntentResult {
        session.startReps()
        return .result()
    }
}
