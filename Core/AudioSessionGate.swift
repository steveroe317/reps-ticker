//
//  AudioSessionGate.swift
//  Ticker
//

import AVFoundation
import os

/// Keeps audio work away from an inactive audio session, and activates and deactivates the
/// session without blocking the main thread.
///
/// Activating an audio session synchronously — `setActive(true)`, or `AVAudioPlayer.play()` and
/// `AVSpeechSynthesizer.speak(_:)` when the session is inactive — blocks the calling thread
/// while the system audio server responds, which on the main thread risks a hang. The gate
/// activates asynchronously instead: work given to it runs at once while the session is
/// active, and otherwise waits, in order, until an activation completes.
///
/// The session becomes inactive again when something interrupts it, such as Siri or a phone
/// call, or the system deactivates it (`interrupted()`), or when `deactivate()` lets other apps' audio come back up; the next work then waits
/// for a fresh activation.
final class AudioSessionGate {
    private enum State {
        case inactive
        case activating
        case active
        case deactivating
    }

    private let activateSession: () async throws -> Void
    private let deactivateSession: () async throws -> Void
    private var state = State.inactive
    private var pending: [() -> Void] = []
    /// Whether `activate()` was called during a deactivation, to run once it completes.
    private var activatesAfterDeactivation = false
    /// Changes on every activation, deactivation, and interruption, so a completion that
    /// arrives after a newer change is ignored.
    private var generation = 0
    /// The activation in progress, if any. Internal so tests can await it.
    private(set) var activation: Task<Void, Never>?
    /// The deactivation in progress, if any. Internal so tests can await it.
    private(set) var deactivation: Task<Void, Never>?

    /// - Parameters:
    ///   - activate: activates the audio session without blocking the main thread.
    ///   - deactivate: deactivates the audio session without blocking the main thread,
    ///     letting other apps' audio come back up.
    init(
        activate: @escaping () async throws -> Void = AudioSessionGate.activateSharedSession,
        deactivate: @escaping () async throws -> Void = AudioSessionGate.deactivateSharedSession
    ) {
        activateSession = activate
        deactivateSession = deactivate
    }

    /// Whether the session is changing state or has work waiting for it. Sound may still be
    /// on its way while this is true.
    var isBusy: Bool {
        state == .activating || state == .deactivating || !pending.isEmpty
    }

    /// Starts activating the session, unless it is already active or activating. During a
    /// deactivation, activates once that completes.
    func activate() {
        switch state {
        case .inactive:
            break
        case .deactivating:
            activatesAfterDeactivation = true
            return
        case .activating, .active:
            return
        }
        state = .activating
        generation += 1
        let generation = generation
        activation = Task { [weak self] in
            let error = await Self.error { try await self?.activateSession() }
            self?.finishActivation(generation: generation, error: error)
        }
    }

    /// Starts deactivating the session if it is active with no work waiting; otherwise does
    /// nothing.
    func deactivate() {
        guard state == .active, pending.isEmpty else { return }
        state = .deactivating
        generation += 1
        let generation = generation
        deactivation = Task { [weak self] in
            let error = await Self.error { try await self?.deactivateSession() }
            self?.finishDeactivation(generation: generation, error: error)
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

    /// Marks the session inactive after the system interrupts or deactivates it, so the next work waits for a fresh activation. Work still
    /// queued, or an activation asked for during a deactivation, gets that activation now.
    func interrupted() {
        generation += 1
        state = .inactive
        activation = nil
        deactivation = nil
        let reactivate = activatesAfterDeactivation || !pending.isEmpty
        activatesAfterDeactivation = false
        if reactivate {
            activate()
        }
    }

    private func finishActivation(generation: Int, error: (any Error)?) {
        guard generation == self.generation else { return }
        activation = nil
        if let error {
            Logger.audio.error("Audio session activation failed: \(error.localizedDescription)")
            state = .inactive
            pending = []  // Playing them anyway would activate the session synchronously.
            return
        }
        state = .active
        runPending()
    }

    private func finishDeactivation(generation: Int, error: (any Error)?) {
        guard generation == self.generation else { return }
        deactivation = nil
        let reactivate = activatesAfterDeactivation || !pending.isEmpty
        activatesAfterDeactivation = false
        if let error {
            // The session is still active, so waiting work can run now.
            Logger.audio.error("Audio session deactivation failed: \(error.localizedDescription)")
            state = .active
            runPending()
            return
        }
        state = .inactive
        if reactivate {
            activate()
        }
    }

    private func runPending() {
        let work = pending
        pending = []
        for item in work {
            item()
        }
    }

    /// Runs `operation`, returning the error it throws, if any.
    private static func error(from operation: () async throws -> Void) async -> (any Error)? {
        do {
            try await operation()
            return nil
        } catch {
            return error
        }
    }

    /// Activates the shared audio session without blocking the main thread: asynchronously on
    /// iOS 27 and watchOS, and with `setActive(true)` on another thread on iOS 26.
    static func activateSharedSession() async throws {
        if #available(iOS 27.0, watchOS 5.0, *) {
            guard try await AVAudioSession.sharedInstance().activate(options: []) else {
                throw SessionError.notActivated
            }
        } else {
            try await setActiveOffMainThread(true)
        }
    }

    /// Deactivates the shared audio session without blocking the main thread, telling other
    /// apps they can bring their audio back up: asynchronously on iOS 27 and watchOS 27, and
    /// with `setActive(false)` on another thread on 26.
    static func deactivateSharedSession() async throws {
        if #available(iOS 27.0, watchOS 27.0, *) {
            let session = AVAudioSession.sharedInstance()
            guard try await session.deactivate(options: .notifyOthersOnDeactivation) else {
                throw SessionError.notDeactivated
            }
        } else {
            try await setActiveOffMainThread(false)
        }
    }

    @concurrent
    private nonisolated static func setActiveOffMainThread(_ active: Bool) async throws {
        let session = AVAudioSession.sharedInstance()
        if active {
            try session.setActive(true)
        } else {
            try session.setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    /// The session reported that it did not change state, without an error.
    private nonisolated enum SessionError: LocalizedError {
        case notActivated
        case notDeactivated

        var errorDescription: String? {
            switch self {
            case .notActivated: "The audio session did not activate."
            case .notDeactivated: "The audio session did not deactivate."
            }
        }
    }
}
