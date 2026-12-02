//
//  CuePlayer.swift
//  Ticker
//

import AVFoundation
#if os(watchOS)
import WatchKit
#endif

/// Plays cues as tones, speech, and, on the watch, haptics.
///
/// Tones and speech wait for the audio session through an `AudioSessionGate`, so they never
/// activate it synchronously on the main thread. Haptics need no audio session and play at once.
final class CuePlayer: CuePlaying {
    private let soundEffects = SoundEffects()
    private let speaker = AVSpeechSynthesizer()
    private let gate: AudioSessionGate

    init(gate: AudioSessionGate = AudioSessionGate()) {
        self.gate = gate
    }

    /// Starts activating the audio session ahead of the first cue. Called at launch.
    func activateAudio() {
        gate.activate()
    }

    func play(_ cues: [Cue]) {
        var sounds: [Cue] = []
        for cue in cues {
            if case .haptic(let haptic) = cue {
                play(haptic)
            } else {
                sounds.append(cue)
            }
        }
        guard !sounds.isEmpty else { return }
        gate.perform { [weak self] in
            self?.playSounds(sounds)
        }
    }

    private func playSounds(_ cues: [Cue]) {
        for cue in cues {
            switch cue {
            case .tone(let tone):
                soundEffects.play(tone)
            case .speak(let text):
                speaker.speak(AVSpeechUtterance(string: text))
            case .haptic:
                break  // Played without waiting for the audio session.
            }
        }
    }

    private func play(_ haptic: Haptic) {
        #if os(watchOS)
        let type: WKHapticType = switch haptic {
        case .directionUp: .directionUp
        case .start: .start
        case .success: .success
        case .stop: .stop
        }
        WKInterfaceDevice.current().play(type)
        #endif
    }
}
