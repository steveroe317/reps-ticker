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

    // MARK: Hand-off

    @Test func restDuringRepsFinishesTheSetFirst() {
        session.startReps()
        session.advance(to: 15)
        cues.reset()
        session.startRest()
        #expect(session.activity == .rest)
        #expect(session.label == "Rest")
        #expect(session.detail == "0:00")
        #expect(session.lastReps == 2)
        #expect(cues.played == [.speak("2 completed"), .speak("rest")])
    }

    @Test func repsDuringRestStopsItSilently() {
        session.startRest()
        session.advance(to: 45)
        cues.reset()
        session.startReps()
        #expect(session.activity == .reps)
        #expect(session.label == "Ready 3")
        #expect(cues.played == [.speak("ready")])
    }

    @Test func restDuringRestStartsOver() {
        session.startRest()
        session.advance(to: 45)
        cues.reset()
        session.startRest()
        #expect(session.detail == "0:00")
        #expect(cues.played == [.speak("rest")])
        session.advance(to: 30)
        #expect(cues.played.last == .speak("thirty seconds"))
    }

    @Test func aHandOffKeepsTheRuntime() {
        session.startReps()
        host.becomeReady()
        session.advance(to: 9)
        session.startRest()
        #expect(host.acquireCount == 1)
        #expect(host.relinquishCount == 0)
        session.stop()
        #expect(host.relinquishCount == 1)
    }

    @Test func aHandOffBeforeTheRuntimeIsReadyWaitsForIt() {
        session.startReps()
        session.startRest()
        #expect(host.acquireCount == 1)
        host.becomeReady()
        #expect(session.activity == .rest)
        session.stop()
        #expect(host.relinquishCount == 1)
    }

    @Test func losingTheRuntimeAfterAHandOffStopsTheNewActivity() {
        session.startReps()
        session.advance(to: 9)
        session.startRest()
        host.loseRuntime()
        #expect(!session.isActive)
        #expect(session.lastReps == 1)
    }

    @Test func restFinishesByItselfAfterFiveMinutes() {
        session.startRest()
        session.advance(to: 299)
        #expect(session.isActive)
        #expect(session.detail == "4:59")
        cues.reset()
        session.advance(to: 300)
        #expect(!session.isActive)
        #expect(cues.played == [.speak("rest finished")])
        #expect(host.relinquishCount == 1)
    }

    @Test func stoppingRestIsSilentAndKeepsLastReps() {
        session.startReps()
        session.advance(to: 9)
        session.startRest()
        cues.reset()
        session.stop()
        #expect(cues.played == [])
        #expect(session.lastReps == 1)
    }

    /// Uses the real clock: about 3.5 s, enough to reach the first rep.
    @Test func theClockAdvancesOncePerSecond() async throws {
        let session = ActivitySession(host: PreviewRuntimeHost(), cuePlayer: cues)
        session.startReps()
        try await Task.sleep(for: .milliseconds(3_500))
        #expect(session.label == "Engage")
        #expect(cues.played == [.speak("ready"), .speak("1")])
        session.stop()
        #expect(!session.isActive)
    }

    @Test func aSequenceFinishesByItself() {
        session.startReps()
        session.advance(to: 9)
        session.stop()
        cues.reset()
        session.start(.sequence(
            .rest,
            segments: [Segment(duration: 2, label: "Rest", startCues: [.speak("rest")])],
            finishCues: [.speak("rest finished")]
        ))
        session.advance(to: 1)
        #expect(session.isActive)
        session.advance(to: 2)
        #expect(!session.isActive)
        #expect(cues.played == [.speak("rest"), .speak("rest finished")])
        #expect(session.lastReps == 1)
        #expect(host.relinquishCount == 2)
    }
}
