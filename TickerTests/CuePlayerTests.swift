//
//  CuePlayerTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

@MainActor
struct CuePlayerTests {
    /// Counts the audio session's changes, and collects the synthesizers made.
    @MainActor
    private final class Audio {
        var activations = 0
        var deactivations = 0
        var synthesizers: [FakeSpeechSynthesizer] = []

        func makeSynthesizer() -> FakeSpeechSynthesizer {
            let synthesizer = FakeSpeechSynthesizer()
            synthesizers.append(synthesizer)
            return synthesizer
        }
    }

    private let audio = Audio()
    private let gate: AudioSessionGate

    init() {
        let audio = audio
        gate = AudioSessionGate(
            activate: { audio.activations += 1 },
            deactivate: { audio.deactivations += 1 }
        )
    }

    private func player(releaseLimit: Duration = .seconds(60)) -> CuePlayer {
        let audio = audio
        return CuePlayer(
            gate: gate,
            speaker: Speaker(stallLimit: .seconds(60)) { audio.makeSynthesizer() },
            releaseLimit: releaseLimit,
            monitorsSession: false
        )
    }

    @Test func losingTheSessionReplacesTheSynthesizerAndReactivatesForTheNextCue() async {
        let player = player()
        player.play([.speak("1")])
        await gate.activation?.value
        player.handle(.sessionLost)
        #expect(audio.synthesizers.count == 2)
        player.play([.speak("2")])
        await gate.activation?.value
        #expect(audio.activations == 2)
        #expect(audio.synthesizers[1].spoken == ["2"])
    }

    @Test func anOutputChangeSpeaksRecentSpeechAgain() async {
        let player = player()
        player.play([.speak("1")])
        await gate.activation?.value
        player.handle(.outputChanged)
        #expect(audio.synthesizers[0].isStopped)
        #expect(audio.synthesizers[1].spoken == ["1"])
        #expect(audio.activations == 1)
    }

    @Test func aReleaseWaitsForSpeechToEnd() async {
        let player = player()
        player.play([.speak("1")])
        await gate.activation?.value
        player.releaseAudio()
        let release = player.release
        let synthesizer = audio.synthesizers[0]
        #expect(audio.deactivations == 0)
        synthesizer.onEvent?(.ended(synthesizer.ids[0]))
        await release?.value
        await gate.deactivation?.value
        #expect(audio.deactivations == 1)
    }

    @Test func aReleaseStopsWaitingForStuckSpeech() async {
        let player = player(releaseLimit: .zero)
        player.play([.speak("1")])
        await gate.activation?.value
        player.releaseAudio()
        await player.release?.value
        await gate.deactivation?.value
        #expect(audio.deactivations == 1)
    }
}
