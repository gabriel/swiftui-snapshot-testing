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
