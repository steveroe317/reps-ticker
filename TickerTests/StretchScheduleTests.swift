//
//  StretchScheduleTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

@MainActor
struct StretchScheduleTests {
    /// Every non-empty set of cues, keyed by the second it plays at.
    private func cues(of schedule: Schedule) -> [Int: [Cue]] {
        var cues: [Int: [Cue]] = [:]
        for second in 0..<(schedule.duration ?? 0) {
            if let step = schedule.step(at: second), !step.cues.isEmpty {
                cues[second] = step.cues
            }
        }
        return cues
    }

    @Test(arguments: [
        (StretchHold.fifteen, 3, 168),
        (.thirty, 3, 258),
        (.sixty, 3, 438),
        (.fifteen, 5, 170),
        (.sixty, 5, 440),
    ])
    func totalLength(hold: StretchHold, leadIn: Int, seconds: Int) {
        let schedule = Schedule.stretch(hold: hold, leadIn: leadIn)
        #expect(schedule.activity == .stretch)
        #expect(schedule.duration == seconds)
        #expect(schedule.step(at: seconds - 1) != nil)
        #expect(schedule.step(at: seconds) == nil)
    }

    @Test func firstRoundLabelsCountDown() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 3)
        let labels = [0, 2, 3, 17, 18, 20, 21, 35, 36, 65].map { schedule.step(at: $0)?.label }
        #expect(labels == [
            "Ready 3", "Ready 1", "Left 15", "Left 1",
            "Ready 3", "Ready 1", "Right 15", "Right 1",
            "Rest 30", "Rest 1",
        ])
    }

    @Test func detailShowsTheRound() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 3)
        let details = [0, 65, 66, 131, 132, 167].map { schedule.step(at: $0)?.detail }
        #expect(details == [
            "Round 1 of 3", "Round 1 of 3",
            "Round 2 of 3", "Round 2 of 3",
            "Round 3 of 3", "Round 3 of 3",
        ])
    }

    @Test func fifteenSecondRoundCues() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 3)
        let firstRound = cues(of: schedule).filter { $0.key < 66 }
        #expect(firstRound == [
            0: [.speak("left"), .haptic(.directionUp)],
            3: [.tone(.high), .haptic(.start)],
            15: [.speak("three")], 16: [.speak("two")], 17: [.speak("one")],
            18: [.speak("right"), .haptic(.directionUp)],
            21: [.tone(.high), .haptic(.start)],
            33: [.speak("three")], 34: [.speak("two")], 35: [.speak("one")],
            36: [.speak("rest")],
        ])
    }

    @Test func onlySixtySecondHoldsSayThirtySecondsHalfway() {
        let sixty = cues(of: .stretch(hold: .sixty, leadIn: 3))
        #expect(sixty[3 + 30] == [.speak("thirty seconds")])
        #expect(sixty[3 + 57] == [.speak("three")])
        let thirty = cues(of: .stretch(hold: .thirty, leadIn: 3)).values
        #expect(!thirty.contains([.speak("thirty seconds")]))
    }

    @Test func noRestAfterTheLastRound() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 3)
        let labels = (132..<168).compactMap { schedule.step(at: $0)?.label }
        #expect(!labels.contains { $0.hasPrefix("Rest") })
        #expect(cues(of: schedule).values.filter { $0 == [.speak("rest")] }.count == 2)
    }

    @Test func aLongerLeadInOnlyLengthensTheFirstReady() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 5)
        #expect(schedule.step(at: 0)?.label == "Ready 5")
        #expect(schedule.step(at: 5)?.label == "Left 15")
        #expect(schedule.step(at: 20)?.label == "Ready 3")
    }

    @Test func finishesWithStretchFinishedAndATap() {
        let schedule = Schedule.stretch(hold: .thirty, leadIn: 3)
        #expect(schedule.finishCues == [.speak("stretch finished"), .haptic(.success)])
        #expect(schedule.stopCues(0) == [])
    }

    // MARK: Resuming after a pause

    @Test func aPausedHoldResumesAfterAReadyCountdown() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 3)
        #expect(schedule.step(at: 11)?.label == "Left 7")
        let resumed = schedule.resuming(at: 11)
        #expect(resumed.duration == (168 - 11) + 3)
        let labels = (0..<8).map { resumed.step(at: $0)?.label }
        #expect(labels == ["Ready 3", "Ready 2", "Ready 1", "Left 7", "Left 6", "Left 5", "Left 4", "Left 3"])
        #expect(resumed.step(at: 0)?.cues == [.speak("left"), .haptic(.directionUp)])
        #expect(resumed.step(at: 0)?.detail == "Round 1 of 3")
        #expect(resumed.step(at: 3)?.cues == [.tone(.high), .haptic(.start)])
        #expect(resumed.step(at: 7)?.cues == [.speak("three")])
        #expect(resumed.step(at: 10)?.label == "Ready 3")
        #expect(resumed.step(at: 10)?.cues == [.speak("right"), .haptic(.directionUp)])
    }

    @Test func aPausedReadyCountdownRestarts() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 3)
        let resumed = schedule.resuming(at: 19)
        #expect(resumed.duration == 168 - 18)
        #expect(resumed.step(at: 0)?.label == "Ready 3")
        #expect(resumed.step(at: 0)?.cues == [.speak("right"), .haptic(.directionUp)])
        #expect(resumed.step(at: 3)?.label == "Right 15")
    }

    @Test func aPausedRestContinuesInPlace() {
        let schedule = Schedule.stretch(hold: .fifteen, leadIn: 3)
        let resumed = schedule.resuming(at: 40)
        #expect(resumed.duration == 168 - 40)
        #expect(resumed.step(at: 0)?.label == "Rest 26")
        #expect(resumed.step(at: 0)?.cues == [])
        #expect(resumed.step(at: 26)?.detail == "Round 2 of 3")
    }

    @Test func repsHaveNoHaptics() {
        let schedule = Schedule.reps(leadIn: 3)
        let cues = (0..<60).flatMap { schedule.step(at: $0)?.cues ?? [] }
        #expect(!cues.contains { if case .haptic = $0 { true } else { false } })
    }
}
