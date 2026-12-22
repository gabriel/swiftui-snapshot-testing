import SwiftUISnapshotTesting
import Testing

struct ExpressionPollingTests {
    @Test
    func timeoutReturnsFalseDuringSuspension() async throws {
        let ready = try await expression(timeout: 0.05) {
            try await Task.sleep(for: .seconds(1))
            return true
        }
        #expect(!ready)
    }

    @Test
    func ignoresLateSuccessEvenIfCancellationIsCaught() async throws {
        let ready = try await expression(timeout: 0.05) {
            try? await Task.sleep(for: .seconds(1))
            return true
        }
        #expect(!ready)
    }

    @Test
    func respectsCallerCancellation() async {
        let caller = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await expression { true }
        }
        await #expect(throws: CancellationError.self) {
            try await caller.value
        }
    }

    @Test
    func cancelsSuspendedPredicateWithCaller() async throws {
        let (started, signal) = AsyncStream<Void>.makeStream()
        let caller = Task {
            defer { signal.finish() }
            return try await expression(timeout: 10) {
                signal.yield()
                try await Task.sleep(for: .seconds(5))
                return true
            }
        }
        var iterator = started.makeAsyncIterator()
        try #require(await iterator.next() != nil)
        caller.cancel()
        await #expect(throws: CancellationError.self) {
            try await caller.value
        }
    }

    @Test
    func propagatesPredicateCancellationBeforeDeadline() async {
        await #expect(throws: CancellationError.self) {
            try await expression(timeout: 10) { throw CancellationError() }
        }
    }

    @Test
    func propagatesPredicateErrors() async {
        struct Failure: Error {}
        await #expect(throws: Failure.self) {
            try await expression { throw Failure() }
        }
    }

    @Test @MainActor
    func retriesUntilReady() async throws {
        var attempts = 0
        let ready = try await expression(timeout: 10) {
            attempts += 1
            return attempts == 3
        }
        #expect(ready)
        #expect(attempts == 3)
    }

    @Test(arguments: [0.0, -1, .nan])
    func expiredTimeoutSkipsEvaluation(timeout: Double) async throws {
        let ready = try await expression(timeout: timeout) {
            Issue.record("An expired timeout should skip the predicate")
            return true
        }
        #expect(!ready)
    }

    @Test
    func acceptsInfiniteTimeout() async throws {
        let ready = try await expression(timeout: .infinity) { true }
        #expect(ready)
    }
}
