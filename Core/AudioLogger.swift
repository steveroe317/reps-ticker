//
//  AudioLogger.swift
//  Ticker
//

import Foundation
import os

extension Logger {
    /// Logs audio-session changes and speech. Route changes, deactivations, and speech are
    /// logged at notice level, so they can still be read after a failure away from Xcode.
    nonisolated static let audio = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Ticker",
        category: "audio"
    )
}
