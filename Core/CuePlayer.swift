//
//  CuePlayer.swift
//  Ticker
//

import AVFoundation
#if os(watchOS)
import WatchKit
#endif

/// Plays cues as tones, speech, and, on the watch, haptics.
final class CuePlayer: CuePlaying {
    private let soundEffects = SoundEffects()
    private let speaker = AVSpeechSynthesizer()

    func play(_ cues: [Cue]) {
        for cue in cues {
            switch cue {
            case .tone(let tone):
                soundEffects.play(tone)
            case .speak(let text):
                speaker.speak(AVSpeechUtterance(string: text))
            case .haptic(let haptic):
                play(haptic)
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
