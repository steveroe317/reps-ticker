//
//  AudioSessionGateTests.swift
//  TickerTests
//

import Testing
@testable import Ticker

/// An activation or deactivation the test completes. Outcomes given before a call starts are
/// kept for it, so tests don't race the gate's task.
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

    /// Waits until the gate has made `count` calls.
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
    private let deactivator = FakeActivator()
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
        let deactivator = deactivator
        gate = AudioSessionGate(
            activate: { try await activator.activate() },
            deactivate: { try await deactivator.activate() }
        )
    }

    /// Activates the gate and waits until it is active.
    private func makeActive() async {
        gate.activate()
        activator.succeed()
        await gate.activation?.value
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

    // MARK: Deactivation

    @Test func deactivatingMakesTheNextWorkReactivate() async {
        await makeActive()
        gate.deactivate()
        #expect(gate.isBusy)
        deactivator.succeed()
        await gate.deactivation?.value
        #expect(!gate.isBusy)
        gate.perform(ran.work("a"))
        #expect(ran.items == [])
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["a"])
        #expect(activator.calls == 2)
        #expect(deactivator.calls == 1)
    }

    @Test func workDuringADeactivationRunsAfterReactivating() async {
        await makeActive()
        gate.deactivate()
        gate.perform(ran.work("a"))
        #expect(activator.calls == 1)  // Waits for the deactivation to finish first.
        deactivator.succeed()
        await gate.deactivation?.value
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["a"])
        #expect(activator.calls == 2)
    }

    @Test func activatingDuringADeactivationReactivatesAfterIt() async {
        await makeActive()
        gate.deactivate()
        gate.activate()
        deactivator.succeed()
        await gate.deactivation?.value
        await activator.waitForCalls(2)
        activator.succeed()
        await gate.activation?.value
        gate.perform(ran.work("a"))
        #expect(ran.items == ["a"])
    }

    @Test func deactivatingIsIgnoredUnlessActiveAndIdle() async {
        gate.deactivate()  // Inactive.
        gate.perform(ran.work("a"))
        gate.deactivate()  // Activating, with work waiting.
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["a"])
        #expect(deactivator.calls == 0)
    }

    @Test func aFailedDeactivationLeavesTheSessionActive() async {
        await makeActive()
        gate.deactivate()
        gate.perform(ran.work("a"))
        deactivator.fail()
        await gate.deactivation?.value
        #expect(ran.items == ["a"])
        gate.perform(ran.work("b"))
        #expect(ran.items == ["a", "b"])
        #expect(activator.calls == 1)
    }

    @Test func aDeactivationFromBeforeAnInterruptionIsIgnored() async {
        await makeActive()
        gate.deactivate()
        let first = gate.deactivation
        await deactivator.waitForCalls(1)
        gate.interrupted()
        gate.perform(ran.work("a"))
        await activator.waitForCalls(2)
        deactivator.succeed()  // Completes the stale deactivation.
        await first?.value
        activator.succeed()
        await gate.activation?.value
        #expect(ran.items == ["a"])
        gate.perform(ran.work("b"))
        #expect(ran.items == ["a", "b"])
    }
}
