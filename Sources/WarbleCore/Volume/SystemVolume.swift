import CoreAudio
import Foundation

@MainActor
public final class SystemVolume: VolumeControl {
    private let hardware: any AudioHardware
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var onChange: (() -> Void)?
    private var listeners: [(object: AudioObjectID, remove: () -> Void)] = []

    public convenience init() {
        self.init(hardware: CoreAudioHardware())
    }

    init(hardware: any AudioHardware) {
        self.hardware = hardware
    }

    public var volume: Double? {
        let output = hardware.defaultOutput()
        guard hardware.isSettable(output, .volume) else { return nil }
        return hardware.float(output, .volume).map(Double.init)
    }

    public var isMuted: Bool {
        hardware.uint32(hardware.defaultOutput(), .mute).map { $0 != 0 } ?? false
    }

    public func set(_ volume: Double) {
        let output = hardware.defaultOutput()
        let clamped = min(max(volume, 0), 1)
        hardware.set(output, .volume, float: Float32(clamped))
        guard hardware.isSettable(output, .mute) else { return }
        if clamped == 0, !isMuted {
            hardware.set(output, .mute, uint32: 1)
        } else if clamped > 0, isMuted {
            hardware.set(output, .mute, uint32: 0)
        }
    }

    public func setMuted(_ muted: Bool) {
        let output = hardware.defaultOutput()
        guard hardware.isSettable(output, .mute) else { return }
        hardware.set(output, .mute, uint32: muted ? 1 : 0)
    }

    public func startListening(_ onChange: @escaping () -> Void) {
        stopListening()
        self.onChange = onChange
        listen(to: AudioObjectID(kAudioObjectSystemObject), .defaultOutput) { [weak self] in
            self?.listenToDevice()
            self?.onChange?()
        }
        listenToDevice()
    }

    public func stopListening() {
        for listener in listeners {
            listener.remove()
        }
        listeners = []
        device = AudioObjectID(kAudioObjectUnknown)
        onChange = nil
    }

    private func listenToDevice() {
        listeners.removeAll { listener in
            guard listener.object == device else { return false }
            listener.remove()
            return true
        }
        device = hardware.defaultOutput()
        for property in [AudioProperty.volume, .mute] {
            listen(to: device, property) { [weak self] in self?.onChange?() }
        }
    }

    private func listen(to object: AudioObjectID, _ property: AudioProperty, _ handler: @escaping @MainActor () -> Void) {
        guard let remove = hardware.listen(to: object, property, handler) else { return }
        listeners.append((object, remove))
    }
}
