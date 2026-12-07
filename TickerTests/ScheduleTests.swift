//
//  ScheduleTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

@MainActor
struct ScheduleTests {
    /// Labels each second with its position, e.g. "B 1/2" for offset 1, 2 remaining.
    private func positionSegment(_ name: String, duration: Int) -> Segment {
        Segment(
            duration: duration,
            label: { "\(name) \($0.offset)/\($0.remaining)" },
            cues: { _ in [] }
        )
    }

    @Test func sequencePlaysOnceThenEnds() {
        let schedule = Schedule.sequence(
            .rest,
            segments: [
                Segment(duration: 2, label: "A", detail: { "\($0.offset)" }, startCues: [.speak("a")]),
                Segment(duration: 1, label: "B", startCues: [.tone(.high)]),
            ],
            finishCues: [.speak("done")]
        )
        #expect(schedule.duration == 3)
        #expect(schedule.activity == .rest)
        #expect(schedule.step(at: 0) == ScheduleStep(label: "A", detail: "0", cues: [.speak("a")]))
        #expect(schedule.step(at: 1) == ScheduleStep(label: "A", detail: "1", cues: []))
        #expect(schedule.step(at: 2) == ScheduleStep(label: "B", detail: "", cues: [.tone(.high)]))
        #expect(schedule.step(at: 3) == nil)
        #expect(schedule.completedCycles(at: 2) == 0)
        #expect(schedule.finishCues == [.speak("done")])
        #expect(schedule.stopCues(5) == [])
    }

    @Test func positionsCountWithinEachSegment() {
        let schedule = Schedule.sequence(
            .rest,
            segments: [positionSegment("A", duration: 2), positionSegment("B", duration: 3)],
            finishCues: []
        )
        let labels = (0..<5).map { schedule.step(at: $0)?.label }
        #expect(labels == ["A 0/2", "A 1/1", "B 0/3", "B 1/2", "B 2/1"])
    }

    @Test func cycleIndexCountsPassesThroughTheBody() {
        let schedule = Schedule.cycle(
            .reps,
            leadIn: [positionSegment("L", duration: 2)],
            body: [
                Segment(duration: 2, label: { "C\($0.cycle)" }, cues: { _ in [] }),
            ],
            stopCues: { _ in [] }
        )
        let labels = (0..<7).map { schedule.step(at: $0)?.label }
        #expect(labels == ["L 0/2", "L 1/1", "C0", "C0", "C1", "C1", "C2"])
    }

    // MARK: Resuming

    /// A (3 s, in place) · B (4 s, after a 2 s lead-in) · C (2 s, from its start).
    private var resumable: Schedule {
        Schedule(
            activity: .stretch,
            leadIn: [],
            body: [
                Segment(
                    duration: 3,
                    label: { "A \($0.offset)/\($0.remaining)" },
                    cues: { $0.offset == 0 ? [.speak("a")] : [] }
                ),
                Segment(
                    duration: 4,
                    label: { "B \($0.offset)/\($0.remaining)" },
                    cues: { position in
                        switch position.offset {
                        case 0: [.tone(.high)]
                        case 2: [.speak("b2")]
                        default: []
                        }
                    },
                    resume: .afterLeadIn(
                        Segment(duration: 2, label: "L", startCues: [.speak("lead")]),
                        continueCues: [.tone(.high), .haptic(.start)]
                    )
                ),
                Segment(duration: 2, label: "C", startCues: [.speak("c")], resume: .fromStart),
            ],
            repeats: false,
            stopCues: { _ in [.speak("stopped")] },
            finishCues: [.speak("done")]
        )
    }

    private func labels(of schedule: Schedule) -> [String?] {
        (0..<(schedule.duration ?? 0)).map { schedule.step(at: $0)?.label }
    }

    @Test func resumingInPlaceContinuesAtTheSameSecond() {
        let resumed = resumable.resuming(at: 1)
        #expect(labels(of: resumed) == ["A 1/2", "A 2/1", "B 0/4", "B 1/3", "B 2/2", "B 3/1", "C", "C"])
        #expect(resumed.step(at: 0)?.cues == [])
        #expect(resumable.resuming(at: 0).step(at: 0)?.cues == [.speak("a")])
    }

    @Test func resumingAfterALeadInContinuesWithItsCues() {
        let resumed = resumable.resuming(at: 5)
        #expect(labels(of: resumed) == ["L", "L", "B 2/2", "B 3/1", "C", "C"])
        #expect(resumed.step(at: 0)?.cues == [.speak("lead")])
        #expect(resumed.step(at: 2)?.cues == [.tone(.high), .haptic(.start), .speak("b2")])
    }

    @Test func resumingAtASegmentsStartDoesNotRepeatACue() {
        let resumed = resumable.resuming(at: 3)
        #expect(resumed.step(at: 2)?.cues == [.tone(.high), .haptic(.start)])
    }

    @Test func resumingFromStartRestartsTheSegment() {
        let resumed = resumable.resuming(at: 8)
        #expect(labels(of: resumed) == ["C", "C"])
        #expect(resumed.step(at: 0)?.cues == [.speak("c")])
    }

    @Test func resumingKeepsTheActivityAndItsEndings() {
        let resumed = resumable.resuming(at: 4)
        #expect(resumed.activity == .stretch)
        #expect(!resumed.repeats)
        #expect(resumed.stopCues(0) == [.speak("stopped")])
        #expect(resumed.finishCues == [.speak("done")])
    }

    @Test func aResumedScheduleCanBeResumedAgain() {
        let resumed = resumable.resuming(at: 5).resuming(at: 3)
        #expect(labels(of: resumed) == ["L", "L", "B 3/1", "C", "C"])
        #expect(resumed.step(at: 2)?.cues == [.tone(.high), .haptic(.start)])
    }

    @Test func emptySequenceEndsImmediately() {
        let schedule = Schedule.sequence(.rest, segments: [], finishCues: [])
        #expect(schedule.duration == 0)
        #expect(schedule.step(at: 0) == nil)
    }

    // MARK: Looking ahead for sound

    @Test func looksAheadToTheNextToneOrSpeech() {
        let schedule = Schedule.sequence(
            .stretch,
            segments: [
                Segment(duration: 2, label: "A", startCues: [.speak("a")]),
                Segment(duration: 2, label: "B", startCues: [.haptic(.start)]),
                Segment(duration: 1, label: "C", startCues: [.tone(.high)]),
            ],
            finishCues: [.speak("done")]
        )
        #expect(schedule.secondsUntilNextSound(after: 0, within: 6) == 4)  // Skips the haptic.
        #expect(schedule.secondsUntilNextSound(after: 0, within: 3) == nil)
        #expect(schedule.secondsUntilNextSound(after: 3, within: 6) == 1)
        #expect(schedule.secondsUntilNextSound(after: 4, within: 6) == 1)  // The finish cues.
    }

    @Test func silentFinishCuesDoNotCountAsSound() {
        let schedule = Schedule.sequence(
            .rest,
            segments: [Segment(duration: 2, label: "A", startCues: [.speak("a")])],
            finishCues: [.haptic(.success)]
        )
        #expect(schedule.secondsUntilNextSound(after: 0, within: 6) == nil)
    }

    @Test func repsAndReadyCountdownsStayWithinTheQuietTime() {
        let quiet = ActivitySession.audioQuietTime
        for leadIn in [3, 5] {
            let reps = Schedule.reps(leadIn: leadIn)
            for second in 0..<(leadIn + 12) {
                #expect(reps.secondsUntilNextSound(after: second, within: quiet) != nil)
            }
            let stretch = Schedule.stretch(hold: .fifteen, leadIn: leadIn)
            #expect(stretch.secondsUntilNextSound(after: 0, within: quiet) == leadIn)
        }
    }

    @Test func restIsQuietBetweenItsAnnouncements() {
        let rest = Schedule.rest()
        let quiet = ActivitySession.audioQuietTime
        #expect(rest.secondsUntilNextSound(after: 0, within: quiet) == nil)
        #expect(rest.secondsUntilNextSound(after: 28, within: quiet) == 2)
        #expect(rest.secondsUntilNextSound(after: 299, within: quiet) == 1)  // "rest finished"
    }
}
