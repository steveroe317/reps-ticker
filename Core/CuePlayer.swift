//
//  CuePlayer.swift
//  Ticker
//

import Foundation
#if os(watchOS)
import WatchKit
#endif

/// Plays cues as tones, speech, and, on the watch, haptics.
///
/// Tones and speech wait for the audio session through an `AudioSessionGate`, so they never
/// activate it synchronously on the main thread. Haptics need no audio session and play at once.
///
/// The audio session lowers other apps' audio while it is active, so the player deactivates it
/// when asked to release audio, once its sounds have finished, and activates it again ahead of
/// the next cue. When the system interrupts the session or the audio output changes, it replaces
/// the speech synthesizer, which may be stuck.
final class CuePlayer: CuePlaying {
    /// How often a pending release checks whether sound has finished.
    private static let releaseCheckInterval = Duration.milliseconds(250)

    private let soundEffects = SoundEffects()
    private let speaker: Speaker
    private let gate: AudioSessionGate
    private let releaseLimit: Duration
    private var monitor: AudioSessionMonitor?
    /// Waits for sound to finish, then deactivates the audio session.
    /// Internal so tests can await it.
    private(set) var release: Task<Void, Never>?

    /// - Parameters:
    ///   - releaseLimit: how long a release waits for sound to finish. Longer than the longest
    ///     cue, so it only cuts off sound that is stuck.
    ///   - monitorsSession: whether to watch the shared session; tests turn this off and call
    ///     `handle(_:)` directly.
    init(
        gate: AudioSessionGate = AudioSessionGate(),
        speaker: Speaker = Speaker(),
        releaseLimit: Duration = .seconds(10),
        monitorsSession: Bool = true
    ) {
        self.gate = gate
        self.speaker = speaker
        self.releaseLimit = releaseLimit
        if monitorsSession {
            monitor = AudioSessionMonitor { [weak self] event in
                self?.handle(event)
            }
        }
    }

    /// Recovers from something the system did to the audio session.
    func handle(_ event: AudioSessionEvent) {
        switch event {
        case .sessionLost:
            speaker.reset()
            gate.interrupted()
        case .outputChanged:
            // Speech cut off moments ago is still worth hearing on the new output.
            for text in speaker.reset() {
                play([.speak(text)])
            }
        }
    }

    func prepareAudio() {
        release?.cancel()
        release = nil
        gate.activate()
    }

    func releaseAudio() {
        guard release == nil else { return }
        let deadline = ContinuousClock.now + releaseLimit
        release = Task { [weak self] in
            // Checks after a moment first, so speech just handed to the synthesizer counts.
            repeat {
                do {
                    try await Task.sleep(for: Self.releaseCheckInterval)
                } catch {
                    return  // Cancelled by prepareAudio().
                }
            } while await self?.isProducingSound() == true && ContinuousClock.now < deadline
            guard let self, !Task.isCancelled else { return }
            release = nil
            gate.deactivate()
        }
    }

    /// Whether sound is playing, or is waiting for the audio session to play.
    private func isProducingSound() async -> Bool {
        if gate.isBusy || speaker.isSpeaking {
            return true
        }
        return await soundEffects.isPlaying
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
        var tones: [Tone] = []
        for cue in cues {
            switch cue {
            case .tone(let tone):
                tones.append(tone)
            case .speak(let text):
                speaker.speak(text)
            case .haptic:
                break  // Played without waiting for the audio session.
            }
        }
        guard !tones.isEmpty else { return }
        // Off the main thread; see SoundEffects.
        Task { [soundEffects] in
            await soundEffects.play(tones)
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
