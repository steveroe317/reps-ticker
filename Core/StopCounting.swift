//
//  StopCounting.swift
//  Ticker
//
//  Created by Steve Roe on 11/1/24.
//

import AppIntents

/// Stops whatever activity is running.
///
/// The type name predates the title and is kept so existing Shortcuts keep working.
struct StopCounting: AppIntent {
    static let title: LocalizedStringResource = "Stop Ticker"
    static let description = IntentDescription("Stops the running reps, rest, or hold.")
    static let openAppWhenRun = false

    @Dependency private var session: ActivitySession

    @MainActor
    func perform() async throws -> some IntentResult {
        session.stop()
        return .result()
    }
}
