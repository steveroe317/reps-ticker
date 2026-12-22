//
//  ResumeActivity.swift
//  Ticker
//

import AppIntents

/// Resumes a paused hold. Does nothing if nothing is paused.
struct ResumeActivity: AppIntent {
    static let title: LocalizedStringResource = "Resume Ticker"
    static let description = IntentDescription("Resumes a paused hold.")
    /// Opens the app: on an iPhone, a stretch resumed in the background would be suspended.
    static let openAppWhenRun = true

    @Dependency private var session: ActivitySession

    @MainActor
    func perform() async throws -> some IntentResult {
        session.resume()
        return .result()
    }
}
