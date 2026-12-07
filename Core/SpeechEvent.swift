//
//  SpeechEvent.swift
//  Ticker
//

/// Progress of an utterance, identified by the ID it was spoken with.
enum SpeechEvent: Equatable {
    case started(Int)
    /// The utterance finished or was cancelled.
    case ended(Int)
}
