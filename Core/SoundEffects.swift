//
//  SoundEffects.swift
//  Ticker
//
//  Created by Steve Roe on 7/8/24.
//

import AVFoundation

/// Preloaded players for the cue tones.
///
/// An actor, so tones play off the main thread: `AVAudioPlayer.play()` can call into the audio
/// session synchronously — after the session has been deactivated to let other audio back up,
/// for example — and Xcode flags that as a hang risk on the main thread.
actor SoundEffects {
    private let players: [Tone: AVAudioPlayer]

    init() {
        var players: [Tone: AVAudioPlayer] = [:]
        for tone in Tone.allCases {
            players[tone] = AVAudioPlayer.bundledWAV(named: tone.fileName)
        }
        self.players = players
    }

    /// Whether any tone is playing.
    var isPlaying: Bool {
        players.values.contains { $0.isPlaying }
    }

    /// Plays tones in order. Skips any whose sound file could not be loaded.
    func play(_ tones: [Tone]) {
        for tone in tones {
            guard let player = players[tone] else { continue }
            player.stop()
            player.play()
        }
    }
}
