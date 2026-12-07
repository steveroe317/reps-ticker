//
//  TickerApp.swift
//  Ticker Watch App
//
//  Created by Steve Roe on 6/30/24.
//

import AppIntents
import AVFoundation
import os
import SwiftUI

@main
struct TickerWatchApp: App {
    @State private var session: ActivitySession

    init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: .duckOthers)
        } catch {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "Ticker", category: "audio")
                .error("Audio session configuration failed: \(error.localizedDescription)")
        }
        // Other apps' audio is lowered while the session is active, so it is activated only
        // while an activity plays cues, never at launch.
        let cuePlayer = CuePlayer()
        let session = ActivitySession(host: WatchRuntimeHost(), cuePlayer: cuePlayer)
        // Intents reach the session through @Dependency, even when they launch the app.
        AppDependencyManager.shared.add(dependency: session)
        _session = State(initialValue: session)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(session)
        }
    }
}
