//
//  ActivitySession.swift
//  Ticker
//

import Foundation

/// Runs one activity at a time: drives its schedule from the clock, plays its cues, and holds
/// the platform runtime while it lasts.
///
/// The app creates one session and shares it through the environment. Views read it and call
/// `startReps()`, `startRest()`, and `stop()`; they never own it.
@Observable
final class ActivitySession {
    /// The running activity, or `nil` when idle.
    private(set) var activity: Activity?
    /// The label for the current second, such as "Ready 3", "Engage", or "Rest".
    private(set) var label = ""
    /// The secondary line for the current second, such as "Reps: 2" or "1:30".
    private(set) var detail = ""
    /// Completed cycles of the current activity: reps, for the rep counter.
    private(set) var count = 0
    /// Reps completed in the last rep activity that was stopped or handed off.
    private(set) var lastReps = 0

    /// Whether an activity is running.
    var isActive: Bool { activity != nil }

    @ObservationIgnored private let host: any RuntimeHost
    @ObservationIgnored private let cuePlayer: any CuePlaying
    @ObservationIgnored private var schedule: Schedule?
    /// The last second advanced to. Cues for it and any earlier second are never played again.
    @ObservationIgnored private var lastSecond = -1
    @ObservationIgnored private var ticker: Task<Void, Never>?
    /// Changes on every start and end, so ticks left over from an earlier activity do nothing.
    @ObservationIgnored private var run = 0
    /// Changes on every acquire and relinquish, so runtime callbacks left over from an earlier
    /// hold do nothing.
    @ObservationIgnored private var hold = 0
    @ObservationIgnored private var runtime = RuntimeState.released

    /// Where the platform runtime stands. One hold spans a run of activities handed off from
    /// one to the next.
    private enum RuntimeState {
        case released
        case acquiring
        case ready
    }

    /// - Parameters:
    ///   - host: keeps the app running during an activity.
    ///   - cuePlayer: plays every activity's cues, for the life of the app.
    init(host: any RuntimeHost, cuePlayer: any CuePlaying = CuePlayer()) {
        self.host = host
        self.cuePlayer = cuePlayer
    }

    /// Starts counting reps. Does nothing if reps are already running.
    func startReps() {
        start(.reps(leadIn: host.leadIn))
    }

    /// Starts a rest. Restarts it from 0:00 if a rest is already running.
    func startRest() {
        start(.rest())
    }

    /// Starts an activity, handing off from any that is running.
    ///
    /// Asking for reps while reps run does nothing. Otherwise the running activity ends as if
    /// stopped — reps record Last Reps and announce "N completed" — and the new one starts from
    /// its beginning, its first cues queued behind the stop cues. The platform runtime is held
    /// across the hand-off rather than released and acquired again.
    ///
    /// The first second's label and cues take effect immediately. The clock starts once the
    /// runtime host is ready, so on watchOS the first activity waits for the extended runtime
    /// session.
    func start(_ schedule: Schedule) {
        if let running = self.schedule {
            if running.activity == .reps, schedule.activity == .reps {
                return
            }
            playStopCues(of: running)
            clearActivity()
        }
        run += 1
        self.schedule = schedule
        activity = schedule.activity
        lastSecond = -1
        count = 0
        advance(to: 0)
        guard isActive else { return }  // An empty sequence finishes at once.
        switch runtime {
        case .ready:
            startTicking(run: run)
        case .acquiring:
            break  // Ticking starts when the host is ready.
        case .released:
            acquireRuntime()
        }
    }

    /// Stops the running activity, playing its stop cues. Does nothing if none is running.
    func stop() {
        guard let schedule else { return }
        playStopCues(of: schedule)
        end()
    }

    /// Moves the activity to a whole second since its clock started, updating the label,
    /// detail, and count and playing that second's cues.
    ///
    /// Seconds at or before the last one advanced to are ignored, so a late tick skips the
    /// cues it missed rather than playing them late. Finishes a non-repeating schedule that has
    /// reached its end. Called by the ticker; internal so tests can drive time directly.
    func advance(to second: Int) {
        guard isActive, let schedule, second > lastSecond else { return }
        lastSecond = second
        count = schedule.completedCycles(at: second)
        guard let step = schedule.step(at: second) else {
            cuePlayer.play(schedule.finishCues)
            end()
            return
        }
        label = step.label
        detail = step.detail
        cuePlayer.play(step.cues)
    }

    /// Records Last Reps for a repeating activity and plays its stop cues.
    private func playStopCues(of schedule: Schedule) {
        if schedule.repeats {
            lastReps = count
        }
        cuePlayer.play(schedule.stopCues(count))
    }

    /// Advances once per second, deriving each second from elapsed time on a monotonic clock
    /// rather than counting ticks, so a delayed tick never makes the activity lag.
    private func startTicking(run: Int) {
        let origin = ContinuousClock.now
        ticker = Task { [weak self] in
            var next = 1
            while true {
                do {
                    try await Task.sleep(
                        until: origin + .seconds(next),
                        tolerance: .zero,
                        clock: .continuous
                    )
                } catch {
                    return  // Cancelled when the activity ends or hands off.
                }
                guard let self, self.run == run else { return }
                let second = Int((ContinuousClock.now - origin) / .seconds(1))
                advance(to: second)
                next = max(second, next) + 1
            }
        }
    }

    private func acquireRuntime() {
        hold += 1
        let hold = hold
        runtime = .acquiring
        host.acquire(
            onReady: { [weak self] in
                guard let self, self.hold == hold else { return }
                runtime = .ready
                if isActive {
                    startTicking(run: run)
                }
            },
            onLost: { [weak self] in
                guard let self, self.hold == hold else { return }
                stop()
            }
        )
    }

    private func releaseRuntime() {
        guard runtime != .released else { return }
        hold += 1
        runtime = .released
        host.relinquish()
    }

    /// Ends the current activity's clock and state, keeping the runtime for a hand-off.
    private func clearActivity() {
        run += 1
        ticker?.cancel()
        ticker = nil
        schedule = nil
        activity = nil
    }

    private func end() {
        clearActivity()
        releaseRuntime()
    }
}
