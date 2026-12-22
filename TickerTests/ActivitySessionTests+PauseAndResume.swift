//
//  ActivitySessionTests+PauseAndResume.swift
//  TickerTests
//

import Testing
@testable import Ticker

/// Pausing and resuming a stretch, the pause limit, the real clock, and leaving the app.
extension ActivitySessionTests {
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
            .speak("resuming"), .haptic(.start), .speak("left"), .haptic(.directionUp)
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

    @Test func leavingTheAppPausesAStretch() {
        session.startStretch(hold: .fifteen)
        session.advance(to: 11)
        cues.reset()
        session.appDidEnterBackground()
        #expect(session.isPaused)
        #expect(session.detail == "Left 7 · Round 1 of 3")
        #expect(cues.played == [.speak("paused"), .haptic(.stop)])
        session.appDidEnterBackground()
        #expect(cues.played == [.speak("paused"), .haptic(.stop)])
    }

    @Test func leavingTheAppStopsReps() {
        session.startReps()
        session.advance(to: 15)
        cues.reset()
        session.appDidEnterBackground()
        #expect(!session.isActive)
        #expect(session.lastReps == 2)
        #expect(cues.played == [.speak("2 completed")])
        #expect(host.relinquishCount == 1)
    }

    @Test func leavingTheAppKeepsARestRunning() {
        session.startRest()
        session.advance(to: 10)
        cues.reset()
        session.appDidEnterBackground()
        #expect(session.isActive)
        #expect(!session.isPaused)
        #expect(session.label == "Rest")
        #expect(cues.played.isEmpty)
        session.advance(to: 90)  // Back in the app: the right time, missed cues skipped.
        #expect(session.detail == "1:30")
        #expect(cues.played == [.speak("one minute thirty")])
    }

    @Test func leavingTheAppWhileIdleDoesNothing() {
        session.appDidEnterBackground()
        #expect(!session.isActive)
        #expect(cues.played.isEmpty)
        #expect(host.acquireCount == 0)
    }
}
