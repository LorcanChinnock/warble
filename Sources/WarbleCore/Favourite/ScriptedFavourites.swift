import AppKit
import Foundation
import WarbleModel

public struct ScriptedFavourites: MusicFavourites {
    public init() {}

    public func isFavourite(title: String) async -> Bool? {
        await run(Favourite.readScript(title: title))
    }

    public func setFavourite(_ favourited: Bool, title: String) async -> Bool? {
        await run(Favourite.setScript(favourited, title: title))
    }

    private func run(_ source: String) async -> Bool? {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: Favourite.music).isEmpty else { return nil }
        let value = await ScriptSource.execute(source, in: Favourite.music) { ScriptValue($0) }.result
        guard case .bool(let favourited)? = value else { return nil }
        return favourited
    }
}
