//
//  RecordingCuePlayer.swift
//  TickerTests
//

@testable import Ticker

/// A cue player that records cues and audio requests instead of acting on them.
@MainActor
final class RecordingCuePlayer: CuePlaying {
    /// A request to lower other apps' audio or let it back up.
    enum AudioRequest: Equatable {
        case prepare
        case release
    }

    private(set) var played: [Cue] = []
    private(set) var audioRequests: [AudioRequest] = []

    func play(_ cues: [Cue]) {
        played += cues
    }

    func prepareAudio() {
        audioRequests.append(.prepare)
    }

    func releaseAudio() {
        audioRequests.append(.release)
    }

    /// Forgets the cues and audio requests recorded so far.
    func reset() {
        played = []
        audioRequests = []
    }
}
