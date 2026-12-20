import Foundation
import Testing
@testable import WarbleModel

@Test func aStreamThatExitsIsCheckedWithTestThenStartedAgain() {
    var supervisor = AdapterSupervisor()
    #expect(supervisor.backend == .adapter)
    #expect(supervisor.streamExited(afterRunning: 300) == .runTest(after: AdapterSupervisor.restartDelays[0]))
    #expect(supervisor.backend == .restarting)
    #expect(supervisor.testExited(status: 0) == .startStream)
    #expect(supervisor.backend == .adapter)
}

@Test func eachExitInARowWaitsLongerThenSwitchesToAppleScript() {
    var supervisor = AdapterSupervisor()
    var previous: TimeInterval = 0
    for _ in AdapterSupervisor.restartDelays {
        let step = supervisor.streamExited(afterRunning: 0.5)
        guard case .runTest(let delay) = step else {
            Issue.record("Expected a test run, got \(step)")
            return
        }
        #expect(delay > previous)
        previous = delay
        #expect(supervisor.testExited(status: 0) == .startStream)
    }
    #expect(supervisor.streamExited(afterRunning: 0.5) == .giveUp)
    #expect(supervisor.backend == .script(because: .gaveUp(testStatus: 0)))
}

@Test func aStreamThatRanAWhileStartsTheCountAgain() {
    var supervisor = AdapterSupervisor()
    for _ in 0..<4 {
        _ = supervisor.streamExited(afterRunning: 0.5)
        _ = supervisor.testExited(status: 0)
    }
    #expect(supervisor.streamExited(afterRunning: AdapterSupervisor.steadyRun) == .runTest(after: AdapterSupervisor.restartDelays[0]))
}

@Test(arguments: [3, 4] as [Int32])
func aTestThatTimesOutIsTriedAgainAFewTimesThenSwitchesToAppleScript(status: Int32) {
    var supervisor = AdapterSupervisor()
    _ = supervisor.streamExited(afterRunning: 300)
    for delay in AdapterSupervisor.testRetryDelays {
        #expect(supervisor.testExited(status: status) == .runTest(after: delay))
        #expect(supervisor.backend == .restarting)
    }
    #expect(supervisor.testExited(status: status) == .giveUp)
    #expect(supervisor.backend == .script(because: .gaveUp(testStatus: status)))
}

@Test func aTestThatPassesOnRetryStartsTheStream() {
    var supervisor = AdapterSupervisor()
    _ = supervisor.streamExited(afterRunning: 300)
    #expect(supervisor.testExited(status: 4) == .runTest(after: AdapterSupervisor.testRetryDelays[0]))
    #expect(supervisor.testExited(status: 0) == .startStream)
    #expect(supervisor.backend == .adapter)
}

@Test func eachExitGetsItsOwnTestRetries() {
    var supervisor = AdapterSupervisor()
    _ = supervisor.streamExited(afterRunning: 300)
    _ = supervisor.testExited(status: 4)
    _ = supervisor.testExited(status: 4)
    _ = supervisor.testExited(status: 0)
    _ = supervisor.streamExited(afterRunning: 300)
    #expect(supervisor.testExited(status: 4) == .runTest(after: AdapterSupervisor.testRetryDelays[0]))
}

@Test(arguments: [1, 2, 255] as [Int32])
func aTestThatCantRunSwitchesToAppleScriptAtOnce(status: Int32) {
    var supervisor = AdapterSupervisor()
    _ = supervisor.streamExited(afterRunning: 300)
    #expect(supervisor.testExited(status: status) == .giveUp)
    #expect(supervisor.backend == .script(because: .gaveUp(testStatus: status)))
}

@Test func anAdapterThatIsntBundledStartsOnAppleScript() {
    #expect(AdapterSupervisor(bundled: false).backend == .script(because: .notBundled))
}
