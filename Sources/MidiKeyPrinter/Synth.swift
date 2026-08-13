import Foundation
import AVFoundation
import MIDICore

/// 해석된 MIDIMessage를 실제 소리로 내는 신디사이저.
///
/// AVAudioEngine에 AVAudioUnitSampler를 물려 소리를 만든다.
/// 샘플러에 macOS 내장 General MIDI 사운드뱅크를 로드해 피아노 음색을 낸다.
/// (별도 SoundFont 파일 없이 Mac에서 바로 소리가 난다. 나중에 .sf2를 로드하면 음색 교체 가능.)
final class Synth {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()

    /// macOS에 기본 포함된 General MIDI 사운드뱅크(.dls) 경로.
    /// 오래전부터 이 위치에 있었지만 OS 구성에 따라 없을 수도 있어, 없으면 기본 사인음으로 대체한다.
    private static let systemSoundBankPath =
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls"

    // General MIDI 멜로딕 악기용 기본 뱅크 번호.
    // (AudioToolbox의 kAUSampler_DefaultMelodicBankMSB / kAUSampler_DefaultBankLSB 값과 동일)
    private static let melodicBankMSB: UInt8 = 0x79
    private static let defaultBankLSB: UInt8 = 0x00
    // General MIDI program 0 = Acoustic Grand Piano.
    private static let acousticGrandPiano: UInt8 = 0

    init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        loadPianoSound()
        startEngine()
    }

    /// 내장 사운드뱅크에서 피아노 음색을 로드한다. 실패해도 앱은 계속 돌아간다(기본 사인음).
    private func loadPianoSound() {
        let url = URL(fileURLWithPath: Self.systemSoundBankPath)
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("내장 사운드뱅크를 찾지 못했습니다. 기본 음색으로 소리를 냅니다: \(url.path)")
            return
        }
        do {
            try sampler.loadSoundBankInstrument(
                at: url,
                program: Self.acousticGrandPiano,
                bankMSB: Self.melodicBankMSB,
                bankLSB: Self.defaultBankLSB
            )
        } catch {
            print("사운드뱅크 로드 실패, 기본 음색으로 대체: \(error)")
        }
    }

    private func startEngine() {
        do {
            try engine.start()
        } catch {
            print("오디오 엔진 시작 실패: \(error)")
        }
    }

    /// 여러 메시지를 순서대로 소리로 낸다.
    func handle(_ messages: [MIDIMessage]) {
        for message in messages {
            handle(message)
        }
    }

    private func handle(_ message: MIDIMessage) {
        switch message {
        case let .noteOn(channel, note, velocity):
            sampler.startNote(note, withVelocity: velocity, onChannel: channel)
        case let .noteOff(channel, note, _):
            sampler.stopNote(note, onChannel: channel)
        case let .controlChange(channel, controller, value):
            sampler.sendController(controller, withValue: value, onChannel: channel)
        case let .programChange(channel, program):
            sampler.sendProgramChange(program, onChannel: channel)
        case let .pitchBend(channel, value):
            sampler.sendPitchBend(value, onChannel: channel)
        case let .channelAftertouch(channel, pressure):
            sampler.sendPressure(pressure, onChannel: channel)
        case let .polyAftertouch(channel, note, pressure):
            sampler.sendPressure(forKey: note, withValue: pressure, onChannel: channel)
        }
    }
}
