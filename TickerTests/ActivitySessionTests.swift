//
//  ActivitySessionTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

/// Drives the session second by second with `advance(to:)`. The fake host never reports ready,
/// so the real clock never ticks.
@MainActor
struct ActivitySessionTests {
    let host = FakeRuntimeHost()
    let cues = RecordingCuePlayer()
    let session: ActivitySession

    init() {
        session = ActivitySession(host: host, cuePlayer: cues)
    }

    @Test func startShowsTheCountdownAndSaysReady() {
        session.startReps()
        #expect(session.isActive)
        #expect(session.label == "Ready 3")
        // `count` is the number of reps done, an Int, not a collection.
        // swiftlint:disable:next empty_count
        #expect(session.count == 0)
        #expect(cues.played == [.speak("ready")])
        #expect(host.acquireCount == 1)
    }

    @Test func eachSecondPlaysItsCuesOnce() {
        session.startReps()
        cues.reset()
        session.advance(to: 3)
        session.advance(to: 3)
        session.advance(to: 2)
        #expect(session.label == "Engage")
        #expect(cues.played == [.speak("1")])
    }

    @Test func aLateTickSkipsMissedCues() {
        session.startReps()
        cues.reset()
        session.advance(to: 9)
        #expect(cues.played == [.speak("2")])
        #expect(session.count == 1)
    }

    @Test func stopRecordsRepsAndAnnouncesThem() {
        session.startReps()
        session.advance(to: 15)
        cues.reset()
        session.stop()
        #expect(!session.isActive)
        #expect(session.lastReps == 2)
        #expect(cues.played == [.speak("2 completed")])
        #expect(host.relinquishCount == 1)
    }

    @Test func stopBeforeTheFirstRepIsSilent() {
        session.startReps()
        session.advance(to: 4)
        cues.reset()
        session.stop()
        #expect(session.lastReps == 0)
        #expect(cues.played == [])
    }

    @Test func stopWhenIdleDoesNothing() {
        session.stop()
        #expect(host.relinquishCount == 0)
        #expect(cues.played == [])
    }

    @Test func startWhileRunningIsIgnored() {
        session.startReps()
        session.advance(to: 9)
        session.startReps()
        #expect(session.count == 1)
        #expect(host.acquireCount == 1)
    }

    @Test func losingTheRuntimeStopsTheActivity() {
        session.startReps()
        session.advance(to: 9)
        host.loseRuntime()
        #expect(!session.isActive)
        #expect(session.lastReps == 1)
        #expect(cues.played.last == .speak("1 completed"))
    }

    @Test func callbacksFromAnEarlierRunAreIgnored() {
        session.startReps()
        session.stop()
        session.startReps()
        host.loseRuntime(fromAcquire: 0)
        #expect(session.isActive)
    }
}
