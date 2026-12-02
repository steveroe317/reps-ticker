//
//  ResumeActivity.swift
//  Ticker
//

import AppIntents

/// Resumes a paused hold. Does nothing if nothing is paused.
struct ResumeActivity: AppIntent {
    static let title: LocalizedStringResource = "Resume Ticker"
    static let description = IntentDescription("Resumes a paused hold.")
    static let openAppWhenRun = false

    @Dependency private var session: ActivitySession

    @MainActor
    func perform() async throws -> some IntentResult {
        session.resume()
        return .result()
    }
}
