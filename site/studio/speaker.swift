import CoreAudio
import Foundation

func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
}

let system = AudioObjectID(kAudioObjectSystemObject)
var defaultOutput = address(kAudioHardwarePropertyDefaultOutputDevice)
var original = AudioObjectID(0)
var size = UInt32(MemoryLayout<AudioObjectID>.size)
AudioObjectGetPropertyData(system, &defaultOutput, 0, nil, &size, &original)
var uidAddress = address(kAudioDevicePropertyDeviceUID)
var uid: Unmanaged<CFString>?
var uidSize = UInt32(MemoryLayout<CFString?>.size)
AudioObjectGetPropertyData(original, &uidAddress, 0, nil, &uidSize, &uid)
let inner = uid!.takeRetainedValue() as String

var made = AudioObjectID(0)
let status = AudioHardwareCreateAggregateDevice([
    kAudioAggregateDeviceNameKey: CommandLine.arguments[1],
    kAudioAggregateDeviceUIDKey: "com.lorcanwashere.warble-studio",
    kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: inner]],
    kAudioAggregateDeviceMainSubDeviceKey: inner,
] as CFDictionary, &made)
print("made", status, made)
fflush(stdout)

func finish() -> Never {
    var device = original
    AudioObjectSetPropertyData(system, &defaultOutput, 0, nil, UInt32(MemoryLayout<AudioObjectID>.size), &device)
    print("removed", AudioHardwareDestroyAggregateDevice(made))
    exit(0)
}
signal(SIGTERM, SIG_IGN)
let stopped = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
stopped.setEventHandler { finish() }
stopped.resume()
DispatchQueue.main.asyncAfter(deadline: .now() + 60) { finish() }
dispatchMain()
