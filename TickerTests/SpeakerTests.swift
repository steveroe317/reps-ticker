//
//  SpeakerTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

@MainActor
struct SpeakerTests {
    @MainActor
    private final class Factory {
        private(set) var made: [FakeSpeechSynthesizer] = []

        func make() -> FakeSpeechSynthesizer {
            let synthesizer = FakeSpeechSynthesizer()
            made.append(synthesizer)
            return synthesizer
        }
    }

    private let factory = Factory()

    private func speaker(
        stallLimit: Duration = .seconds(60),
        recentLimit: Duration = .seconds(60)
    ) -> Speaker {
        let factory = factory
        return Speaker(stallLimit: stallLimit, recentLimit: recentLimit) { factory.make() }
    }

    @Test func speaksUntilEveryUtteranceEnds() {
        let speaker = speaker()
        speaker.speak("1")
        speaker.speak("2")
        let synthesizer = factory.made[0]
        #expect(synthesizer.spoken == ["1", "2"])
        synthesizer.onEvent?(.started(synthesizer.ids[0]))
        synthesizer.onEvent?(.ended(synthesizer.ids[0]))
        #expect(speaker.isSpeaking)
        synthesizer.onEvent?(.ended(synthesizer.ids[1]))
        #expect(!speaker.isSpeaking)
        #expect(speaker.watchdog == nil)
    }

    @Test func aResetReplacesTheSynthesizerAndReturnsRecentSpeech() {
        let speaker = speaker()
        speaker.speak("1")
        speaker.speak("2")
        #expect(speaker.reset() == ["1", "2"])
        #expect(factory.made[0].isStopped)
        #expect(factory.made.count == 2)
        #expect(!speaker.isSpeaking)
        speaker.speak("3")
        #expect(factory.made[0].spoken == ["1", "2"])
        #expect(factory.made[1].spoken == ["3"])
    }

    @Test func aResetDropsOldSpeech() {
        let speaker = speaker(recentLimit: .zero)
        speaker.speak("1")
        #expect(speaker.reset() == [])
    }

    @Test func theReplacedSynthesizerIsIgnored() {
        let speaker = speaker()
        speaker.speak("1")
        speaker.reset()
        speaker.speak("2")
        #expect(factory.made[0].onEvent == nil)
        #expect(speaker.isSpeaking)
    }

    @Test func aStalledSynthesizerIsReplaced() async {
        let speaker = speaker(stallLimit: .milliseconds(20))
        speaker.speak("1")
        speaker.speak("2")
        await speaker.watchdog?.value
        #expect(factory.made.count == 2)
        #expect(!speaker.isSpeaking)
        #expect(factory.made[1].spoken == [])  // The backlog is not read out in a burst.
        speaker.speak("3")
        #expect(factory.made[1].spoken == ["3"])
    }

    @Test func progressRestartsTheWatchdog() {
        let speaker = speaker()
        speaker.speak("1")
        let first = speaker.watchdog
        factory.made[0].onEvent?(.started(factory.made[0].ids[0]))
        #expect(first?.isCancelled == true)
        #expect(speaker.watchdog?.isCancelled == false)
    }
}
