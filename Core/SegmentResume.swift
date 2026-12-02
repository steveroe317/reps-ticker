//
//  SegmentResume.swift
//  Ticker
//

/// How a segment picks up when its activity is resumed after a pause.
enum SegmentResume {
    /// Continue at the paused second, with no lead-in.
    case inPlace
    /// Restart the segment from its first second, such as a Ready countdown.
    case fromStart
    /// Play `leadIn`, then continue at the paused second, playing `continueCues` there.
    /// Indirect, because a `Segment` holds its own `SegmentResume`.
    indirect case afterLeadIn(Segment, continueCues: [Cue])
}
