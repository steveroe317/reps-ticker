//
//  SystemSpeechSynthesizer.swift
//  Ticker
//

import AVFoundation

/// Speaks through an `AVSpeechSynthesizer`.
final class SystemSpeechSynthesizer: NSObject, SpeechSynthesizing {
    var onEvent: ((SpeechEvent) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    /// Utterances in progress and their IDs. Keeps each utterance alive, so its identity stays
    /// unique until it ends.
    private var utterances: [ObjectIdentifier: (utterance: AVSpeechUtterance, id: Int)] = [:]

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, id: Int) {
        let utterance = AVSpeechUtterance(string: text)
        utterances[ObjectIdentifier(utterance)] = (utterance, id)
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func started(_ key: ObjectIdentifier) {
        guard let id = utterances[key]?.id else { return }
        onEvent?(.started(id))
    }

    private func ended(_ key: ObjectIdentifier) {
        guard let id = utterances.removeValue(forKey: key)?.id else { return }
        onEvent?(.ended(id))
    }
}

// The synthesizer does not promise which thread it calls its delegate on.
extension SystemSpeechSynthesizer: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didStart utterance: AVSpeechUtterance
    ) {
        let key = ObjectIdentifier(utterance)
        Task { @MainActor in started(key) }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        let key = ObjectIdentifier(utterance)
        Task { @MainActor in ended(key) }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        let key = ObjectIdentifier(utterance)
        Task { @MainActor in ended(key) }
    }
}
