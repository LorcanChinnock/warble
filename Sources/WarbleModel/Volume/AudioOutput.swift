import Foundation

public struct AudioOutput: Identifiable, Equatable, Sendable {
    public let id: UInt32
    public let name: String
    public let transport: Transport
    public let isHeadphoneJack: Bool
    public let hasOutputChannels: Bool
    public let canBeDefault: Bool
    public let isHidden: Bool

    public init(id: UInt32, name: String, transport: Transport, isHeadphoneJack: Bool = false, hasOutputChannels: Bool = true, canBeDefault: Bool = true, isHidden: Bool = false) {
        self.id = id
        self.name = name
        self.transport = transport
        self.isHeadphoneJack = isHeadphoneJack
        self.hasOutputChannels = hasOutputChannels
        self.canBeDefault = canBeDefault
        self.isHidden = isHidden
    }

    public enum Transport: Equatable, Sendable {
        case builtIn, bluetooth, usb, hdmi, displayPort, airPlay, thunderbolt, virtual, aggregate, other

        public init(code: UInt32) {
            switch code {
            case fourCharCode("bltn"): self = .builtIn
            case fourCharCode("blue"), fourCharCode("blea"): self = .bluetooth
            case fourCharCode("usb "): self = .usb
            case fourCharCode("hdmi"): self = .hdmi
            case fourCharCode("dprt"): self = .displayPort
            case fourCharCode("airp"): self = .airPlay
            case fourCharCode("thun"): self = .thunderbolt
            case fourCharCode("virt"): self = .virtual
            case fourCharCode("grup"), fourCharCode("cagg"): self = .aggregate
            default: self = .other
            }
        }
    }

    public static func choices(_ devices: [AudioOutput]) -> [AudioOutput] {
        devices
            .filter { $0.hasOutputChannels && $0.canBeDefault && !$0.isHidden }
            .sorted { lhs, rhs in
                if (lhs.transport == .builtIn) != (rhs.transport == .builtIn) { return lhs.transport == .builtIn }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    public var symbol: String {
        switch transport {
        case .builtIn:
            if isHeadphoneJack { "headphones" }
            else if name.contains("MacBook") { "laptopcomputer" }
            else { "desktopcomputer" }
        case .bluetooth:
            if name.localizedCaseInsensitiveContains("AirPods Max") { "airpods.max" }
            else if name.localizedCaseInsensitiveContains("AirPods Pro") { "airpods.pro" }
            else if name.localizedCaseInsensitiveContains("AirPods") { "airpods" }
            else { "headphones" }
        case .hdmi, .displayPort: "display"
        case .airPlay: "airplayaudio"
        case .usb, .thunderbolt, .virtual, .aggregate, .other: "hifispeaker"
        }
    }
}

private func fourCharCode(_ code: String) -> UInt32 {
    code.utf8.reduce(0) { $0 << 8 | UInt32($1) }
}
