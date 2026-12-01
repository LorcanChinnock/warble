import Foundation

public enum PreviewEnding: Equatable, Sendable {
    case paused
    case emptyNotch
    case bareScreen

    public static let beat: Duration = .milliseconds(1500)

    public init(pauseDelay: PauseDelay, visibility: VirtualNotchVisibility) {
        switch (pauseDelay, visibility) {
        case (_, .off): self = .bareScreen
        case (.always, _): self = .paused
        case (_, .always): self = .emptyNotch
        case (_, .whenPlaying): self = .bareScreen
        }
    }
}
