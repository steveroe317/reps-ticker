//
//  Speaker.swift
//  Ticker
//

import os

/// Speaks cues, replacing its speech synthesizer when it may be stuck.
///
/// A synthesizer queues utterances, so one that never finishes — because the AirPods it was
/// playing to disconnected, for example — would silence every later one. `reset()` replaces
/// the synthesizer when the audio session changes under it, and a watchdog replaces it when it
/// makes no progress.
final class Speaker {
    private struct Utterance {
        let id: Int
        let text: String
        let queued: ContinuousClock.Instant
    }

    private let makeSynthesizer: () -> any SpeechSynthesizing
    private let stallLimit: Duration
    private let recentLimit: Duration
    private var synthesizer: any SpeechSynthesizing
    /// Utterances that have not ended, oldest first.
    private var utterances: [Utterance] = []
    private var lastID = 0
    /// Replaces the synthesizer if it makes no progress. Internal so tests can await it.
    private(set) var watchdog: Task<Void, Never>?

    /// - Parameters:
    ///   - stallLimit: how long the synthesizer may go without starting or ending an utterance
    ///     while it has any. Longer than the longest cue, and than the synthesizer takes to
    ///     start up on the watch.
    ///   - recentLimit: how old an utterance may be and still be worth speaking again.
    ///   - makeSynthesizer: creates a synthesizer, at first and for each replacement.
    init(
        stallLimit: Duration = .seconds(8),
        recentLimit: Duration = .seconds(2),
        makeSynthesizer: @escaping () -> any SpeechSynthesizing = { SystemSpeechSynthesizer() }
    ) {
        self.stallLimit = stallLimit
        self.recentLimit = recentLimit
        self.makeSynthesizer = makeSynthesizer
        synthesizer = makeSynthesizer()
        listen()
    }

    /// Whether anything is being spoken or is waiting to be.
    var isSpeaking: Bool { !utterances.isEmpty }

    /// Speaks `text` after anything already queued.
    func speak(_ text: String) {
        lastID += 1
        utterances.append(Utterance(id: lastID, text: text, queued: .now))
        if watchdog == nil {
            startWatchdog()
        }
        synthesizer.speak(text, id: lastID)
    }

    /// Replaces the synthesizer, dropping everything it had not finished.
    /// - Returns: the dropped texts recent enough to speak again, oldest first.
    @discardableResult
    func reset() -> [String] {
        let now = ContinuousClock.now
        let recent = utterances.filter { now - $0.queued < recentLimit }.map(\.text)
        Logger.audio.notice("Replacing the synthesizer, dropping \(self.utterances.count) utterances")
        watchdog?.cancel()
        watchdog = nil
        utterances = []
        synthesizer.onEvent = nil
        synthesizer.stop()  // So it can't come back and speak stale cues.
        synthesizer = makeSynthesizer()
        listen()
        return recent
    }

    private func listen() {
        synthesizer.onEvent = { [weak self] event in
            self?.handle(event)
        }
    }

    private func handle(_ event: SpeechEvent) {
        switch event {
        case .started(let id):
            Logger.audio.notice("Speech \(id) started")
        case .ended(let id):
            Logger.audio.notice("Speech \(id) ended")
            utterances.removeAll { $0.id == id }
        }
        watchdog?.cancel()
        watchdog = nil
        if isSpeaking {
            startWatchdog()
        }
    }

    private func startWatchdog() {
        watchdog = Task { [weak self, stallLimit] in
            do {
                try await Task.sleep(for: stallLimit)
            } catch {
                return  // Cancelled by progress or a reset.
            }
            guard let self, !Task.isCancelled else { return }
            Logger.audio.error("Speech made no progress")
            reset()
        }
    }
}
