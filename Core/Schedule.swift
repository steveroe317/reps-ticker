//
//  Schedule.swift
//  Ticker
//

/// The timeline of an activity: its segments, and what to play when it is stopped or finishes.
///
/// A schedule is pure data. `ActivitySession` asks it what happens at each whole second since
/// the activity started.
struct Schedule {
    /// What kind of activity this is; decides what happens when another is started.
    let activity: Activity
    /// Segments played once at the start.
    let leadIn: [Segment]
    /// Segments after the lead-in. Repeated until stopped when `repeats` is true; otherwise
    /// played once, after which the activity finishes.
    let body: [Segment]
    /// Whether `body` repeats.
    let repeats: Bool
    /// Cues for when the user stops the activity, given the number of completed cycles.
    let stopCues: (_ completedCycles: Int) -> [Cue]
    /// Cues for when a non-repeating schedule reaches its end.
    let finishCues: [Cue]

    /// A schedule whose body repeats until the user stops it, such as reps.
    static func cycle(
        _ activity: Activity,
        leadIn: [Segment],
        body: [Segment],
        stopCues: @escaping (_ completedCycles: Int) -> [Cue]
    ) -> Schedule {
        precondition(!body.isEmpty, "A repeating schedule needs at least one segment.")
        return Schedule(
            activity: activity,
            leadIn: leadIn,
            body: body,
            repeats: true,
            stopCues: stopCues,
            finishCues: []
        )
    }

    /// A schedule that plays its segments once and then finishes on its own.
    static func sequence(
        _ activity: Activity,
        segments: [Segment],
        finishCues: [Cue]
    ) -> Schedule {
        Schedule(
            activity: activity,
            leadIn: [],
            body: segments,
            repeats: false,
            stopCues: { _ in [] },
            finishCues: finishCues
        )
    }

    /// Total length in seconds, or `nil` for a schedule that repeats.
    var duration: Int? {
        repeats ? nil : leadInDuration + bodyDuration
    }

    /// The number of full passes through the body completed at a second. Always 0 for a
    /// schedule that does not repeat.
    func completedCycles(at second: Int) -> Int {
        guard repeats, second >= leadInDuration else { return 0 }
        return (second - leadInDuration) / bodyDuration
    }

    /// The label, detail, and cues at a whole second since the start, or `nil` once a non-repeating
    /// schedule has ended.
    func step(at second: Int) -> ScheduleStep? {
        precondition(second >= 0, "Seconds are counted from the start of the activity.")
        if second < leadInDuration {
            return Self.step(in: leadIn, at: second, cycle: 0)
        }
        let bodySecond = second - leadInDuration
        if repeats {
            return Self.step(
                in: body,
                at: bodySecond % bodyDuration,
                cycle: bodySecond / bodyDuration
            )
        }
        return Self.step(in: body, at: bodySecond, cycle: 0)
    }

    /// How many seconds after `second` the next tone or speech plays, or `nil` if none plays
    /// within `limit` seconds. A non-repeating schedule's finish cues count as playing at its end.
    ///
    /// Lets `ActivitySession` hold other audio down ahead of a cue and let it back up during a
    /// long quiet stretch.
    func secondsUntilNextSound(after second: Int, within limit: Int) -> Int? {
        for ahead in 1...limit {
            guard let step = step(at: second + ahead) else {
                return finishCues.contains(where: \.isSound) ? ahead : nil
            }
            if step.cues.contains(where: \.isSound) {
                return ahead
            }
        }
        return nil
    }

    /// The rest of this schedule from a paused second, as a new schedule to run from its start.
    ///
    /// The segment containing `second` picks up as its `resume` says: in place, from its
    /// start, or after a lead-in. The segments after it follow unchanged. The activity and the
    /// stop and finish cues stay the same, so a resumed schedule can itself be paused and
    /// resumed.
    ///
    /// - Parameter second: a second within this schedule, which must not repeat.
    func resuming(at second: Int) -> Schedule {
        precondition(!repeats, "Only schedules that play once can be resumed.")
        let segments = leadIn + body
        var start = 0
        for (index, segment) in segments.enumerated() {
            let end = start + segment.duration
            if second < end {
                let offset = second - start
                let after = Array(segments[(index + 1)...])
                let resumed: [Segment] = switch segment.resume {
                case .inPlace:
                    [segment.trimmed(from: offset, startCues: [])]
                case .fromStart:
                    [segment]
                case .afterLeadIn(let lead, let continueCues):
                    [lead, segment.trimmed(from: offset, startCues: continueCues)]
                }
                return Schedule(
                    activity: activity,
                    leadIn: [],
                    body: resumed + after,
                    repeats: false,
                    stopCues: stopCues,
                    finishCues: finishCues
                )
            }
            start = end
        }
        preconditionFailure("The second must fall within the schedule.")
    }

    private var leadInDuration: Int {
        leadIn.reduce(0) { $0 + $1.duration }
    }

    private var bodyDuration: Int {
        body.reduce(0) { $0 + $1.duration }
    }

    /// Finds the segment containing `second` (counted from the start of `segments`), or `nil`
    /// if `second` is past their end.
    private static func step(in segments: [Segment], at second: Int, cycle: Int) -> ScheduleStep? {
        var start = 0
        for segment in segments {
            let end = start + segment.duration
            if second < end {
                let position = SegmentPosition(
                    offset: second - start,
                    remaining: end - second,
                    cycle: cycle
                )
                return ScheduleStep(
                    label: segment.label(position),
                    detail: segment.detail(position),
                    cues: segment.cues(position)
                )
            }
            start = end
        }
        return nil
    }
}
