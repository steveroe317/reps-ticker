//
//  RestScheduleTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

@MainActor
struct RestScheduleTests {
    let schedule = Schedule.rest()

    @Test func lastsFiveMinutesWithNoLeadIn() {
        #expect(schedule.activity == .rest)
        #expect(schedule.duration == 300)
        #expect(schedule.step(at: 0)?.label == "Rest")
        #expect(schedule.step(at: 299)?.label == "Rest")
        #expect(schedule.step(at: 300) == nil)
    }

    @Test func speaksElapsedTimeEveryThirtySeconds() {
        var cues: [Int: [Cue]] = [:]
        for second in 0..<300 {
            if let step = schedule.step(at: second), !step.cues.isEmpty {
                cues[second] = step.cues
            }
        }
        #expect(cues == [
            0: [.speak("rest")],
            30: [.speak("thirty seconds")],
            60: [.speak("one minute")],
            90: [.speak("one minute thirty")],
            120: [.speak("two minutes")],
            150: [.speak("two minutes thirty")],
            180: [.speak("three minutes")],
            210: [.speak("three minutes thirty")],
            240: [.speak("four minutes")],
            270: [.speak("four minutes thirty")],
        ])
    }

    @Test func finishesWithRestFinishedAndATap() {
        #expect(schedule.finishCues == [.speak("rest finished"), .haptic(.success)])
    }

    @Test func stoppingIsSilent() {
        #expect(schedule.stopCues(0) == [])
    }

    @Test func detailShowsElapsedTime() {
        let details = [0, 9, 30, 90, 299].map { schedule.step(at: $0)?.detail }
        #expect(details == ["0:00", "0:09", "0:30", "1:30", "4:59"])
    }
}
