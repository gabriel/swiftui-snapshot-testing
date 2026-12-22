import Foundation

/// Polls a main-actor expression until it succeeds or the timeout expires.
/// Returns false on timeout and propagates caller cancellation and expression errors.
/// Cancellation is cooperative, so an in-flight expression may delay the return.
public func expression(
    timeout: TimeInterval = 1.0,
    _ expression: @MainActor @escaping () async throws -> Bool
)
    async throws -> Bool
{
    try Task.checkCancellation()
    guard timeout > 0 else { return false }

    let clock = ContinuousClock()
    // Durations outside the representable range effectively have no deadline.
    let deadline = timeout < Double(Int64.max) ? clock.now + .seconds(timeout) : nil

    @MainActor
    func poll() async throws -> Bool {
        while true {
            try Task.checkCancellation()
            if let deadline, clock.now >= deadline { return false }
            if try await expression() {
                return deadline.map { clock.now < $0 } ?? true
            }
            await Task.yield()
        }
    }

    return try await withThrowingTaskGroup(of: Bool.self) { group in
        defer { group.cancelAll() }
        if let deadline {
            group.addTask {
                try await clock.sleep(until: deadline)
                return false
            }
        }
        group.addTask { try await poll() }
        let result = try await group.next()!
        try Task.checkCancellation()
        return result
    }
}
