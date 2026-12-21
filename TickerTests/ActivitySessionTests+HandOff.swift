//
//  ActivitySessionTests+HandOff.swift
//  TickerTests
//

import Testing
@testable import Ticker

/// Starting one activity while another runs, and activities that finish by themselves.
extension ActivitySessionTests {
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
}
