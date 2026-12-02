//
//  TickerApp.swift
//  Ticker Watch App
//
//  Created by Steve Roe on 6/30/24.
//

import AVFoundation
import os
import SwiftUI

@main
struct TickerWatchApp: App {
    @State private var session: ActivitySession

    init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: .allowBluetoothA2DP)
        } catch {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "Ticker", category: "audio")
                .error("Audio session configuration failed: \(error.localizedDescription)")
        }
        // Activates asynchronously: activating synchronously here would block launch.
        let cuePlayer = CuePlayer()
        cuePlayer.activateAudio()
        _session = State(initialValue: ActivitySession(host: WatchRuntimeHost(), cuePlayer: cuePlayer))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(session)
        }
    }
}
