//
//  ActivitySessionTests+OtherAudio.swift
//  TickerTests
//

import Testing
@testable import Ticker

/// When the session lowers other audio and when it lets it back up.
extension ActivitySessionTests {
    @Test func repsKeepOtherAudioLowered() {
        session.startReps()
        for second in 1...20 {
            session.advance(to: second)
        }
        #expect(!cues.audioRequests.contains(.release))
        #expect(cues.audioRequests.first == .prepare)
        cues.reset()
        session.stop()
        #expect(cues.audioRequests == [.release])
    }

    @Test func restLetsOtherAudioUpBetweenAnnouncements() {
        session.startRest()
        #expect(cues.audioRequests == [.prepare, .release])
        cues.reset()
        for second in 1...27 {
            session.advance(to: second)
        }
        #expect(cues.audioRequests.allSatisfy { $0 == .release })
        cues.reset()
        session.advance(to: 28)
        #expect(cues.audioRequests == [.prepare])
        cues.reset()
        session.advance(to: 29)
        session.advance(to: 30)  // "thirty seconds", then quiet again.
        #expect(cues.audioRequests == [.prepare, .release])
    }

    @Test func aStretchHoldLetsOtherAudioUpUntilTheCountdown() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 3)  // The hold starts: a tone, then 11 quiet seconds.
        #expect(cues.audioRequests.last == .release)
        cues.reset()
        session.advance(to: 13)
        #expect(cues.audioRequests == [.prepare])
    }

    @Test func pausingLetsOtherAudioUpAndResumingLowersIt() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 11)
        cues.reset()
        session.pause()
        #expect(cues.audioRequests == [.release])
        cues.reset()
        session.resume()
        #expect(cues.audioRequests.first == .prepare)
        #expect(!cues.audioRequests.contains(.release))  // The Ready countdown is short.
    }

    @Test func finishingLetsOtherAudioUp() {
        session.startRest()
        session.advance(to: 300)
        #expect(!session.isActive)
        #expect(cues.audioRequests.last == .release)
    }
}
