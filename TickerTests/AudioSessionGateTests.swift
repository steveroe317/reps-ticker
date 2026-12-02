//
//  AudioSessionGateTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

/// An activation the test completes. Outcomes given before an activation starts are kept
/// for it, so tests don't race the gate's task.
@MainActor
private final class FakeActivator {
    struct Failure: Error {}

    private(set) var calls = 0
    private var waiting: [CheckedContinuation<Void, any Error>] = []
    private var outcomes: [Result<Void, any Error>] = []

    func activate() async throws {
        calls += 1
        if !outcomes.isEmpty {
            try outcomes.removeFirst().get()
            return
        }
        try await withCheckedThrowingContinuation { waiting.append($0) }
    }

    func succeed() {
        complete(.success(()))
    }

    func fail() {
        complete(.failure(Failure()))
    }

    /// Waits until the gate has started `count` activations.
    func waitForCalls(_ count: Int) async {
        while calls < count {
            await Task.yield()
        }
    }

    private func complete(_ outcome: Result<Void, any Error>) {
        if waiting.isEmpty {
            outcomes.append(outcome)
        } else {
            waiting.removeFirst().resume(with: outcome)
        }
    }
}

@MainActor
struct AudioSessionGateTests {
    private let activator = FakeActivator()
    private let gate: AudioSessionGate
    private var ran = Recorder()

    /// Records which work ran, in order.
    @MainActor
    final class Recorder {
        private(set) var items: [String] = []

        func work(_ name: String) -> () -> Void {
            { self.items.append(name) }
        }
    }

    init() {
        let activator = activator
        gate = AudioSessionGate(activate: { try await activator.activate() }, observesInterruptions: false)
    }

    @Test func workRunsAtOnceWhileActive() async {
        gate.activate()
        activator.succeed()
        await gate.activation?.value
        gate.perform(ran.work("a"))
        #expect(ran.items == ["a"])
    }

    @Test func queuedWorkRunsInOrderAfterActivation() async {
        gate.perform(ran.work("a"))
        gate.perform(ran.work("b"))
        #expect(ran.items == [])
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["a", "b"])
        #expect(activator.calls == 1)
    }

    @Test func activatesOnlyOnceAtATime() async {
        gate.activate()
        gate.activate()
        gate.perform(ran.work("a"))
        activator.succeed()
        await gate.activation?.value
        #expect(activator.calls == 1)
        #expect(ran.items == ["a"])
    }

    @Test func aFailureDropsQueuedWorkAndTheNextWorkRetries() async {
        gate.perform(ran.work("a"))
        activator.fail()
        await gate.activation?.value
        #expect(ran.items == [])
        gate.perform(ran.work("b"))
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["b"])
        #expect(activator.calls == 2)
    }

    @Test func anInterruptionMakesTheNextWorkReactivate() async {
        gate.activate()
        activator.succeed()
        await gate.activation?.value
        gate.interrupted()
        gate.perform(ran.work("a"))
        #expect(ran.items == [])
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["a"])
        #expect(activator.calls == 2)
    }

    @Test func anActivationFromBeforeAnInterruptionIsIgnored() async {
        gate.perform(ran.work("a"))
        let first = gate.activation
        await activator.waitForCalls(1)
        gate.interrupted()  // Work is queued, so this starts a second activation.
        await activator.waitForCalls(2)
        activator.succeed()  // Completes the first, stale activation.
        await first?.value
        #expect(ran.items == [])
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["a"])
    }
}
