//
//  FakeSpeechSynthesizer.swift
//  TickerTests
//

@testable import Ticker

/// A synthesizer that records what it is given and makes progress only when told to.
@MainActor
final class FakeSpeechSynthesizer: SpeechSynthesizing {
    var onEvent: ((SpeechEvent) -> Void)?
    private(set) var spoken: [String] = []
    private(set) var ids: [Int] = []
    private(set) var isStopped = false

    func speak(_ text: String, id: Int) {
        spoken.append(text)
        ids.append(id)
    }

    func stop() {
        isStopped = true
    }
}
