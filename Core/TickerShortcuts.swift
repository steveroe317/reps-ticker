//
//  TickerShortcuts.swift
//  Ticker
//

import AppIntents

/// Siri phrases and Shortcuts actions that work without any setup, on iPhone, iPad, and watch.
struct TickerShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartCounting(),
            phrases: [
                "Start \(.applicationName)",
                "Count reps with \(.applicationName)",
            ],
            shortTitle: "Start Reps",
            systemImageName: "figure.core.training"
        )
        AppShortcut(
            intent: StartRest(),
            phrases: [
                "Rest with \(.applicationName)",
                "Start \(.applicationName) rest",
            ],
            shortTitle: "Rest",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: StartHold(),
            phrases: [
                "Hold with \(.applicationName)",
                "Hold \(\.$hold) with \(.applicationName)",
                "Stretch with \(.applicationName)",
                "Stretch \(\.$hold) with \(.applicationName)",
            ],
            shortTitle: "Hold",
            systemImageName: "figure.flexibility"
        )
        AppShortcut(
            intent: PauseActivity(),
            phrases: ["Pause \(.applicationName)"],
            shortTitle: "Pause",
            systemImageName: "pause.circle"
        )
        AppShortcut(
            intent: ResumeActivity(),
            phrases: ["Resume \(.applicationName)"],
            shortTitle: "Resume",
            systemImageName: "play.circle"
        )
        AppShortcut(
            intent: StopCounting(),
            phrases: ["Stop \(.applicationName)"],
            shortTitle: "Stop",
            systemImageName: "stop.circle"
        )
    }
}
