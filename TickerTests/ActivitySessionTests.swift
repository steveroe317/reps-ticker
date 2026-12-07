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
        #expect(cues.played == [.speak("rest finished"), .haptic(.success)])
        #expect(host.relinquishCount == 1)
    }

    @Test func stretchDuringRepsFinishesTheSetFirst() {
        session.startReps()
        session.advance(to: 15)
        cues.reset()
        session.startStretch(hold: .fifteen)
        #expect(session.activity == .stretch)
        #expect(session.label == "Ready 3")
        #expect(session.detail == "Round 1 of 3")
        #expect(session.lastReps == 2)
        #expect(cues.played == [.speak("2 completed"), .speak("left"), .haptic(.directionUp)])
        #expect(host.acquireCount == 1)
    }

    @Test func stretchDuringRestStopsItSilently() {
        session.startRest()
        session.advance(to: 45)
        cues.reset()
        session.startStretch(hold: .thirty)
        #expect(session.activity == .stretch)
        #expect(cues.played == [.speak("left"), .haptic(.directionUp)])
    }

    @Test func repsAndRestDuringStretchStopItSilently() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 10)
        cues.reset()
        session.startRest()
        #expect(session.activity == .rest)
        #expect(cues.played == [.speak("rest")])
        session.startStretch(hold: .fifteen)
        cues.reset()
        session.startReps()
        #expect(session.activity == .reps)
        #expect(cues.played == [.speak("ready")])
    }

    @Test func stretchDuringStretchStartsOver() {
        session.startStretch(hold: .sixty)
        session.advance(to: 40)
        session.startStretch(hold: .fifteen)
        #expect(session.label == "Ready 3")
        session.advance(to: 3)
        #expect(session.label == "Left 15")
    }

    @Test func stretchFinishesByItself() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 167)
        #expect(session.isActive)
        cues.reset()
        session.advance(to: 168)
        #expect(!session.isActive)
        #expect(cues.played == [.speak("stretch finished"), .haptic(.success)])
        #expect(host.relinquishCount == 1)
    }

    @Test func stoppingStretchIsSilent() {
        session.startStretch(hold: .thirty)
        session.advance(to: 20)
        cues.reset()
        session.stop()
        #expect(!session.isActive)
        #expect(cues.played == [])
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

    // MARK: Pause and resume

    @Test func pausingAStretchShowsWhereItStopped() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 11)
        cues.reset()
        session.pause()
        #expect(session.isPaused)
        #expect(session.isActive)
        #expect(session.label == "Paused")
        #expect(session.detail == "Left 7 · Round 1 of 3")
        #expect(cues.played == [.speak("paused"), .haptic(.stop)])
        session.advance(to: 12)
        #expect(session.label == "Paused")
        #expect(host.relinquishCount == 0)
        session.pause()
        #expect(cues.played == [.speak("paused"), .haptic(.stop)])
    }

    @Test func resumingCountsDownThenContinuesWhereItStopped() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 11)
        session.pause()
        cues.reset()
        session.resume()
        #expect(!session.isPaused)
        #expect(session.label == "Ready 3")
        #expect(session.detail == "Round 1 of 3")
        #expect(cues.played == [
            .speak("resuming"), .haptic(.start), .speak("left"), .haptic(.directionUp),
        ])
        cues.reset()
        session.advance(to: 3)
        #expect(session.label == "Left 7")
        #expect(cues.played == [.tone(.high), .haptic(.start)])
        #expect(host.acquireCount == 1)
    }

    @Test func stoppingWhilePausedIsSilent() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 11)
        session.pause()
        cues.reset()
        session.stop()
        #expect(!session.isActive)
        #expect(!session.isPaused)
        #expect(cues.played == [])
        #expect(host.relinquishCount == 1)
    }

    @Test func restWhilePausedHandsOff() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 11)
        session.pause()
        cues.reset()
        session.startRest()
        #expect(session.activity == .rest)
        #expect(!session.isPaused)
        #expect(session.label == "Rest")
        #expect(cues.played == [.speak("rest")])
        #expect(host.relinquishCount == 0)
    }

    @Test func onlyAStretchCanBePaused() {
        session.startReps()
        #expect(!session.canPause)
        session.pause()
        #expect(!session.isPaused)
        session.startRest()
        session.pause()
        #expect(!session.isPaused)
        session.resume()
        #expect(session.label == "Rest")
    }

    @Test func aLongPauseStopsTheStretch() async throws {
        let session = ActivitySession(host: host, cuePlayer: cues, pauseLimit: .milliseconds(100))
        session.startStretch(hold: .fifteen)
        session.pause()
        try await Task.sleep(for: .milliseconds(400))
        #expect(!session.isActive)
        #expect(host.relinquishCount == 1)
    }

    @Test func resumingCancelsThePauseLimit() async throws {
        let session = ActivitySession(host: host, cuePlayer: cues, pauseLimit: .milliseconds(100))
        session.startStretch(hold: .fifteen)
        session.pause()
        session.resume()
        try await Task.sleep(for: .milliseconds(400))
        #expect(session.isActive)
        session.stop()
    }

    /// Uses the real clock for about 1.3 s.
    @Test func theRuntimeBecomingReadyWhilePausedDoesNotStartTheClock() async throws {
        session.startStretch(hold: .fifteen)
        session.pause()
        host.becomeReady()
        try await Task.sleep(for: .milliseconds(1_300))
        #expect(session.label == "Paused")
        session.stop()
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

    // MARK: Lowering other audio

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
