//
//  Schedules.swift
//  Ticker
//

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
    /// finished" at 5:00, when it ends on its own. Shows the elapsed time as its detail.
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
        return .sequence(.rest, segments: [rest], finishCues: [.speak("rest finished")])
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
