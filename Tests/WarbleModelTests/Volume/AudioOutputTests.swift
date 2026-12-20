import Testing
@testable import WarbleModel

private let speakers = AudioOutput(id: 1, name: "MacBook Air Speakers", transport: .builtIn)

@Test func thePickerHidesDevicesThatCantPlayOrBeTheDefault() {
    let devices = [
        speakers,
        AudioOutput(id: 2, name: "Microsoft Teams Audio", transport: .virtual, canBeDefault: false),
        AudioOutput(id: 3, name: "MacBook Air Microphone", transport: .builtIn, hasOutputChannels: false),
        AudioOutput(id: 4, name: "Hidden Driver", transport: .virtual, isHidden: true),
    ]
    #expect(AudioOutput.choices(devices) == [speakers])
}

@Test func builtInSpeakersComeFirstAndTheRestByName() {
    let airPods = AudioOutput(id: 5, name: "Lorcan's AirPods Pro", transport: .bluetooth)
    let display = AudioOutput(id: 6, name: "dell U2723QE", transport: .displayPort)
    #expect(AudioOutput.choices([airPods, display, speakers]).map(\.id) == [1, 6, 5])
}

@Test(arguments: [
    (UInt32(0x626C_746E), AudioOutput.Transport.builtIn),
    (0x626C_7565, .bluetooth),
    (0x7573_6220, .usb),
    (0x6169_7270, .airPlay),
    (0, .other),
])
func transportCodesAreReadFromCoreAudiosFourCharacterCodes(code: UInt32, transport: AudioOutput.Transport) {
    #expect(AudioOutput.Transport(code: code) == transport)
}

@Test(arguments: [
    (speakers, "laptopcomputer"),
    (AudioOutput(id: 1, name: "iMac Speakers", transport: .builtIn), "desktopcomputer"),
    (AudioOutput(id: 1, name: "External Headphones", transport: .builtIn, isHeadphoneJack: true), "headphones"),
    (AudioOutput(id: 1, name: "Lorcan's AirPods Pro", transport: .bluetooth), "airpods.pro"),
    (AudioOutput(id: 1, name: "AirPods Max", transport: .bluetooth), "airpods.max"),
    (AudioOutput(id: 1, name: "AirPods", transport: .bluetooth), "airpods"),
    (AudioOutput(id: 1, name: "WH-1000XM5", transport: .bluetooth), "headphones"),
    (AudioOutput(id: 1, name: "LG HDR 4K", transport: .hdmi), "display"),
    (AudioOutput(id: 1, name: "Scarlett 2i2", transport: .usb), "hifispeaker"),
])
func eachOutputHasTheSymbolControlCentreShows(output: AudioOutput, symbol: String) {
    #expect(output.symbol == symbol)
}
