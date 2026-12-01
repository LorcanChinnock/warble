import Foundation

public struct AdapterSupervisor: Equatable, Sendable {
    public enum Step: Equatable, Sendable {
        case runTest(after: TimeInterval)
        case startStream
        case giveUp
    }

    public enum Backend: Equatable, Sendable {
        case adapter
        case restarting
        case script(because: Reason)
    }

    public enum Reason: Equatable, Sendable {
        case notBundled
        case gaveUp(testStatus: Int32?)
    }

    public static let restartDelays: [TimeInterval] = [1, 2, 4, 8, 16]
    public static let steadyRun: TimeInterval = 60
    public static let testRetryDelays: [TimeInterval] = [2, 10]

    private var restarts = 0
    private var testRetries = 0
    public private(set) var lastTestStatus: Int32?

    public private(set) var backend: Backend

    public init(bundled: Bool = true) {
        backend = bundled ? .adapter : .script(because: .notBundled)
    }

    public mutating func streamExited(afterRunning duration: TimeInterval) -> Step {
        if duration >= Self.steadyRun {
            restarts = 0
        }
        guard restarts < Self.restartDelays.count else { return giveUp() }
        defer { restarts += 1 }
        testRetries = 0
        backend = .restarting
        return .runTest(after: Self.restartDelays[restarts])
    }

    public mutating func testExited(status: Int32) -> Step {
        lastTestStatus = status
        switch status {
        case 0:
            backend = .adapter
            return .startStream
        case 3, 4:
            guard testRetries < Self.testRetryDelays.count else { return giveUp() }
            defer { testRetries += 1 }
            return .runTest(after: Self.testRetryDelays[testRetries])
        default:
            return giveUp()
        }
    }

    private mutating func giveUp() -> Step {
        backend = .script(because: .gaveUp(testStatus: lastTestStatus))
        return .giveUp
    }
}
