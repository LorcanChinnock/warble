import Foundation
import Testing
@testable import WarbleModel

@MainActor
@Test func theRunnerSendsCommandsToTheSource() async {
    let source = FakeSource()
    let runner = makeRunner()
    runner.source = source
    runner.perform(.send(.nextTrack))
    for _ in 0..<100 where await source.sent.isEmpty {
        await Task.yield()
    }
    #expect(await source.sent == [.nextTrack])
}
