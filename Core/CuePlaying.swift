//
//  CuePlaying.swift
//  Ticker
//

/// Produces cues. Abstracted so `ActivitySession` can be tested without audio.
protocol CuePlaying {
    /// Produces each cue in order.
    func play(_ cues: [Cue])

    /// Gets audio ready ahead of a cue, lowering other apps' audio, and cancels any pending
    /// `releaseAudio()`.
    func prepareAudio()

    /// Lets other apps' audio come back up once the cues already playing have finished.
    /// The next cue or `prepareAudio()` lowers it again.
    func releaseAudio()
}
