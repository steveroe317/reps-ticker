//
//  ScheduleStep.swift
//  Ticker
//

/// What an activity shows and plays at one second.
struct ScheduleStep: Equatable {
    let label: String
    let detail: String
    let cues: [Cue]
}
