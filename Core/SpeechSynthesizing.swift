//
//  SpeechSynthesizing.swift
//  Ticker
//

/// Speaks text in order and reports its progress.
protocol SpeechSynthesizing: AnyObject {
    var onEvent: ((SpeechEvent) -> Void)? { get set }

    /// Speaks `text` after anything already queued.
    func speak(_ text: String, id: Int)

    /// Stops speaking and clears the queue.
    func stop()
}
