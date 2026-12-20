import Testing
@testable import WarbleCore

@MainActor
@Test func theOutputsOfferedHaveDistinctIDs() {
    let ids = CoreAudioOutputs().all.map(\.id)
    #expect(Set(ids).count == ids.count)
}
