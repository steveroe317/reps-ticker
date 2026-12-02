//
//  AudioSessionGate.swift
//  Ticker
//

import AVFoundation
import os

/// Keeps audio work away from an inactive audio session.
///
/// Activating an audio session synchronously — `setActive(true)`, or `AVAudioPlayer.play()` and
/// `AVSpeechSynthesizer.speak(_:)` when the session is inactive — blocks the calling thread
/// while the system audio server responds, which on the main thread risks a hang. The gate
/// activates asynchronously instead: work given to it runs at once while the session is
/// active, and otherwise waits, in order, until an activation completes.
///
/// The session becomes inactive again when something interrupts it, such as Siri or a phone
/// call; the next work then waits for a fresh activation. The gate never deactivates.
final class AudioSessionGate {
    private enum State {
        case inactive
        case activating
        case active
    }

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Ticker",
        category: "audio"
    )

    private let activateSession: () async throws -> Void
    private var state = State.inactive
    private var pending: [() -> Void] = []
    /// Changes on every interruption, so an activation that started before one is ignored.
    private var generation = 0
    private var interruptionObservers: [Task<Void, Never>] = []
    /// The activation in progress, if any. Internal so tests can await it.
    private(set) var activation: Task<Void, Never>?

    /// - Parameters:
    ///   - activate: activates the audio session without blocking the main thread.
    ///   - observesInterruptions: whether to watch for interruptions of the shared session;
    ///     tests turn this off and call `interrupted()` directly.
    init(
        activate: @escaping () async throws -> Void = AudioSessionGate.activateSharedSession,
        observesInterruptions: Bool = true
    ) {
        activateSession = activate
        if observesInterruptions {
            observeInterruptions()
        }
    }

    deinit {
        for observer in interruptionObservers {
            observer.cancel()
        }
    }

    /// Starts activating the session, unless it is already active or activating.
    func activate() {
        guard state == .inactive else { return }
        state = .activating
        generation += 1
        let generation = generation
        activation = Task { [weak self] in
            let error: (any Error)?
            do {
                try await self?.activateSession()
                error = nil
            } catch let activationError {
                error = activationError
            }
            self?.finishActivation(generation: generation, error: error)
        }
    }

    /// Runs `work` now if the session is active; otherwise queues it and activates the session.
    func perform(_ work: @escaping () -> Void) {
        if state == .active {
            work()
            return
        }
        pending.append(work)
        activate()
    }

    /// Marks the session inactive, so the next work waits for a fresh activation. Work still
    /// queued stays queued for that activation.
    func interrupted() {
        generation += 1
        state = .inactive
        activation = nil
        if !pending.isEmpty {
            activate()
        }
    }

    private func finishActivation(generation: Int, error: (any Error)?) {
        guard generation == self.generation else { return }
        activation = nil
        if let error {
            Self.logger.error("Audio session activation failed: \(error.localizedDescription)")
            state = .inactive
            pending = []  // Playing them anyway would activate the session synchronously.
            return
        }
        state = .active
        let work = pending
        pending = []
        for item in work {
            item()
        }
    }

    private func observeInterruptions() {
        let center = NotificationCenter.default
        let began = AVAudioSession.InterruptionType.began.rawValue
        interruptionObservers = [
            Task { [weak self] in
                for await note in center.notifications(named: AVAudioSession.interruptionNotification) {
                    let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                    if type == began {
                        self?.interrupted()
                    }
                }
            },
            Task { [weak self] in
                let resets = center.notifications(
                    named: AVAudioSession.mediaServicesWereResetNotification
                )
                for await _ in resets {
                    self?.interrupted()
                }
            },
        ]
    }

    /// Activates the shared audio session without blocking the main thread: asynchronously on
    /// iOS 27 and watchOS, and with `setActive(true)` on another thread on iOS 26.
    static func activateSharedSession() async throws {
        if #available(iOS 27.0, watchOS 5.0, *) {
            guard try await AVAudioSession.sharedInstance().activate(options: []) else {
                throw ActivationError.notActivated
            }
        } else {
            try await setActiveOffMainThread()
        }
    }

    @concurrent
    private nonisolated static func setActiveOffMainThread() async throws {
        try AVAudioSession.sharedInstance().setActive(true)
    }

    /// The session reported that it did not activate, without an error.
    private nonisolated enum ActivationError: LocalizedError {
        case notActivated

        var errorDescription: String? { "The audio session did not activate." }
    }
}
