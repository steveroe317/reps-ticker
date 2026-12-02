//
//  Segment.swift
//  Ticker
//

/// A span of whole seconds in an activity, with its own label and cues.
struct Segment {
    /// Length in seconds; at least 1.
    let duration: Int
    /// The on-screen label for each second of the segment.
    let label: (SegmentPosition) -> String
    /// A secondary line for each second, such as the rep count or elapsed time.
    let detail: (SegmentPosition) -> String
    /// The cues to play at each second of the segment; usually empty.
    let cues: (SegmentPosition) -> [Cue]
    /// How the segment picks up after a pause.
    let resume: SegmentResume

    init(
        duration: Int,
        label: @escaping (SegmentPosition) -> String,
        detail: @escaping (SegmentPosition) -> String = { _ in "" },
        cues: @escaping (SegmentPosition) -> [Cue],
        resume: SegmentResume = .inPlace
    ) {
        precondition(duration > 0, "A segment must last at least one second.")
        self.duration = duration
        self.label = label
        self.detail = detail
        self.cues = cues
        self.resume = resume
    }

    /// A segment with a fixed label whose cues all play at its first second.
    init(
        duration: Int,
        label: String,
        detail: @escaping (SegmentPosition) -> String = { _ in "" },
        startCues: [Cue],
        resume: SegmentResume = .inPlace
    ) {
        self.init(
            duration: duration,
            label: { _ in label },
            detail: detail,
            cues: { $0.offset == 0 ? startCues : [] },
            resume: resume
        )
    }

    /// The part of this segment from `offset` on, for resuming after a pause.
    ///
    /// Labels, details, and cues are those of the original at the same second. The first
    /// second plays `startCues`, then the original's cues there that `startCues` doesn't
    /// already include, so resuming at a segment's own start doesn't play a cue twice.
    func trimmed(from offset: Int, startCues: [Cue]) -> Segment {
        precondition((0..<duration).contains(offset), "The offset must fall within the segment.")
        let label = label
        let detail = detail
        let cues = cues
        let original: (SegmentPosition) -> SegmentPosition = {
            SegmentPosition(offset: $0.offset + offset, remaining: $0.remaining, cycle: $0.cycle)
        }
        return Segment(
            duration: duration - offset,
            label: { label(original($0)) },
            detail: { detail(original($0)) },
            cues: { position in
                let originalCues = cues(original(position))
                guard position.offset == 0 else { return originalCues }
                return startCues + originalCues.filter { !startCues.contains($0) }
            },
            resume: resume
        )
    }
}
