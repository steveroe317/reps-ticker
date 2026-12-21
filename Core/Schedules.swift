//
//  Schedules.swift
//  Ticker
//

import Foundation

extension Schedule {
    /// Six-second reps — engage 2 s, pause 1 s, back 2 s, pause 1 s — after a "Ready" countdown.
    ///
    /// Speaks "ready" when the countdown starts and the number of each rep as it begins. Plays
    /// a low tone at each pause and a high tone at the start of the return. Shows the completed
    /// reps as its detail. Stopping announces "N completed" once at least one rep is done.
    ///
    /// - Parameter leadIn: length of the "Ready" countdown in seconds; varies by platform.
    static func reps(leadIn: Int) -> Schedule {
        // `cycle` is the number of reps already completed: 0 during the countdown and the
        // first rep.
        let repsDone: (SegmentPosition) -> String = { "Reps: \($0.cycle)" }
        let ready = Segment(
            duration: leadIn,
            label: { "Ready \($0.remaining)" },
            detail: repsDone,
            cues: { $0.offset == 0 ? [.speak("ready")] : [] }
        )
        let engage = Segment(
            duration: 2,
            label: { _ in "Engage" },
            detail: repsDone,
            cues: { position in
                guard position.offset == 0 else { return [] }
                // The rep starting now is one more than those already completed.
                let nextRep = position.cycle + 1
                return [.speak(String(nextRep))]
            }
        )
        return .cycle(
            .reps,
            leadIn: [ready],
            body: [
                engage,
                Segment(duration: 1, label: "Pause", detail: repsDone, startCues: [.tone(.low)]),
                Segment(duration: 2, label: "Back", detail: repsDone, startCues: [.tone(.high)]),
                Segment(duration: 1, label: "Pause", detail: repsDone, startCues: [.tone(.low)]),
            ],
            stopCues: { completed in
                completed > 0 ? [.speak("\(completed) completed")] : []
            }
        )
    }

    /// Length of a rest, in seconds. A timeout rather than a target: the user is expected to
    /// stop the rest when ready to go again.
    static let restLength = 300

    /// Interval between spoken elapsed-time cues during a rest, in seconds.
    static let restCueInterval = 30

    /// A rest between sets: no lead-in, elapsed time spoken every 30 seconds, and "rest
    /// finished" with a tap at 5:00, when it ends on its own. Shows the elapsed time as its detail.
    /// Stopping it is silent.
    static func rest() -> Schedule {
        let rest = Segment(
            duration: restLength,
            label: { _ in "Rest" },
            detail: { Duration.seconds($0.offset).formatted(.time(pattern: .minuteSecond)) },
            cues: { position in
                if position.offset == 0 {
                    return [.speak("rest")]
                }
                guard position.offset.isMultiple(of: restCueInterval) else { return [] }
                return [.speak(spokenElapsed(seconds: position.offset))]
            }
        )
        return .sequence(
            .rest,
            segments: [rest],
            finishCues: [.speak("rest finished"), .haptic(.success)]
        )
    }

    /// Rounds in a stretch routine.
    static let stretchRounds = 3

    /// Seconds to get into position before every side after the first.
    static let stretchRepositionLength = 3

    /// Length of the rest between stretch rounds, in seconds.
    static let stretchRestLength = 30

    /// A two-sided stretch routine: three rounds of Ready · Left · Ready · Right, with a 30 s
    /// rest between rounds and none after the last.
    ///
    /// Each Ready segment announces its side and taps the wrist; each hold starts with a high
    /// tone and a tap, counts down "three", "two", "one" at its end, and, for a 60 s hold, says
    /// "thirty seconds" halfway. The labels count down; the detail shows the round. Ends with
    /// "stretch finished" and a tap. Stopping it is silent.
    ///
    /// After a pause, a hold resumes at the paused second after a fresh Ready countdown, a
    /// Ready countdown restarts, and a rest continues in place.
    ///
    /// - Parameters:
    ///   - hold: how long each side is held.
    ///   - leadIn: length of the first Ready segment in seconds; varies by platform. Later
    ///     Ready segments last `stretchRepositionLength`.
    static func stretch(hold: StretchHold, leadIn: Int) -> Schedule {
        var segments: [Segment] = []
        for round in 1...stretchRounds {
            let roundDetail: (SegmentPosition) -> String = { _ in
                "Round \(round) of \(stretchRounds)"
            }
            // A Ready countdown that announces the side. It restarts if paused, since it is
            // already a countdown.
            let ready: (_ side: String, _ duration: Int) -> Segment = { side, duration in
                Segment(
                    duration: duration,
                    label: { "Ready \($0.remaining)" },
                    detail: roundDetail,
                    cues: { position in
                        position.offset == 0
                            ? [.speak(side.lowercased()), .haptic(.directionUp)]
                            : []
                    },
                    resume: .fromStart
                )
            }
            for side in ["Left", "Right"] {
                let isFirst = round == 1 && side == "Left"
                segments.append(ready(side, isFirst ? leadIn : stretchRepositionLength))
                // A paused hold resumes after a fresh Ready countdown, at the second it was
                // paused, starting with the hold's tone and tap.
                segments.append(Segment(
                    duration: hold.seconds,
                    label: { "\(side) \($0.remaining)" },
                    detail: roundDetail,
                    cues: { holdCues(at: $0, hold: hold) },
                    resume: .afterLeadIn(
                        ready(side, stretchRepositionLength),
                        continueCues: [.tone(.high), .haptic(.start)]
                    )
                ))
            }
            if round < stretchRounds {
                segments.append(Segment(
                    duration: stretchRestLength,
                    label: { "Rest \($0.remaining)" },
                    detail: roundDetail,
                    cues: { $0.offset == 0 ? [.speak("rest")] : [] }
                ))
            }
        }
        return .sequence(
            .stretch,
            segments: segments,
            finishCues: [.speak("stretch finished"), .haptic(.success)]
        )
    }

    /// Cues within one stretch hold: a tone and tap at the start, "thirty seconds" halfway
    /// through a 60 s hold, and a spoken 3-2-1 over the last three seconds.
    private static func holdCues(at position: SegmentPosition, hold: StretchHold) -> [Cue] {
        if position.offset == 0 {
            return [.tone(.high), .haptic(.start)]
        }
        if hold == .sixty, position.offset == 30 {
            return [.speak("thirty seconds")]
        }
        switch position.remaining {
        case 3: return [.speak("three")]
        case 2: return [.speak("two")]
        case 1: return [.speak("one")]
        default: return []
        }
    }

    /// Elapsed time as words for speech: "thirty seconds", "one minute", "one minute thirty",
    /// "two minutes", and so on.
    ///
    /// - Parameter seconds: a positive multiple of 30, under ten minutes.
    private static func spokenElapsed(seconds: Int) -> String {
        precondition(seconds > 0 && seconds.isMultiple(of: 30), "Spoken on half minutes only.")
        let numbers = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
        let minutes = seconds / 60
        let halfMinute = seconds % 60 == 30
        guard minutes > 0 else { return "thirty seconds" }
        let minuteWord = numbers.indices.contains(minutes) ? numbers[minutes] : String(minutes)
        let unit = minutes == 1 ? "minute" : "minutes"
        return halfMinute ? "\(minuteWord) \(unit) thirty" : "\(minuteWord) \(unit)"
    }
}
