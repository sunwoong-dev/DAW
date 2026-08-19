import Foundation
import AVFoundation
import MIDICore

/// 해석된 MIDIMessage를 실제 소리로 내는 신디사이저.
///
/// AVAudioEngine에 AVAudioUnitSampler를 물려 소리를 만든다.
/// 샘플러에 macOS 내장 General MIDI 사운드뱅크를 로드해 악기 음색을 낸다.
/// (별도 SoundFont 파일 없이 Mac에서 바로 소리가 난다. 나중에 .sf2를 로드하면 음색 교체 가능.)
///
/// CLI(`MidiKeyPrinter`)와 GUI(`MidiKeyPrinterUI`)가 이 타입을 공유해서 쓴다.
public final class Synth {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()

    /// macOS에 기본 포함된 General MIDI 사운드뱅크(.dls) 경로.
    /// 오래전부터 이 위치에 있었지만 OS 구성에 따라 없을 수도 있어, 없으면 기본 사인음으로 대체한다.
    private static let systemSoundBankPath =
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls"

    // 뱅크 번호. (AudioToolbox의 kAUSampler_* 상수 값과 동일)
    // 멜로딕 악기와 타악(드럼) 악기는 서로 다른 뱅크에서 로드한다.
    private static let melodicBankMSB: UInt8 = 0x79     // kAUSampler_DefaultMelodicBankMSB
    private static let percussionBankMSB: UInt8 = 0x78  // kAUSampler_DefaultPercussionBankMSB
    private static let defaultBankLSB: UInt8 = 0x00
    /// 마우스로 드럼 패드를 클릭했을 때 자동으로 떼주는 시간(초). 실제 건반은 noteOff로 뗀다.
    private static let padTriggerDuration: TimeInterval = 0.3

    /// 현재 로드된 악기. GUI가 버튼 강조 등에 쓴다.
    public private(set) var currentInstrument: GMInstrument = .acousticGrandPiano
    /// 드럼(타악) 악기가 로드되면 true. 이때는 입력 건반을 drumMap으로 재배치한다.
    public private(set) var isDrumMode = false
    /// 입력 건반 → 타악기 배치. 원하는 대로 바꿔 끼울 수 있다.
    public var drumMap = DrumMap.standard

    public init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        loadInstrument(.acousticGrandPiano) // 기본 음색: 피아노
        startEngine()
    }

    /// 내장 사운드뱅크에서 주어진 GM 악기를 로드한다. 실패해도 앱은 계속 돌아간다(기본 음색).
    /// program 번호만 바꾸면 같은 사운드뱅크로 기타·현악·관악 등 다른 악기를 낼 수 있다.
    public func loadInstrument(_ instrument: GMInstrument) {
        let url = URL(fileURLWithPath: Self.systemSoundBankPath)
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("내장 사운드뱅크를 찾지 못했습니다. 기본 음색으로 소리를 냅니다: \(url.path)")
            return
        }
        let bankMSB = instrument.usesPercussionBank ? Self.percussionBankMSB : Self.melodicBankMSB
        do {
            try sampler.loadSoundBankInstrument(
                at: url,
                program: instrument.program,
                bankMSB: bankMSB,
                bankLSB: Self.defaultBankLSB
            )
            currentInstrument = instrument
            isDrumMode = instrument.usesPercussionBank
            print("악기 로드: \(instrument.name)")
        } catch {
            print("악기 로드 실패(\(instrument.name)), 기본 음색으로 대체: \(error)")
        }
    }

    private func startEngine() {
        do {
            try engine.start()
        } catch {
            print("오디오 엔진 시작 실패: \(error)")
        }
    }

    /// 드럼 모드일 때 입력 건반에 배정된 타악기의 GM note를 돌려준다.
    /// 드럼 모드가 아니거나 배정 안 된 건반이면 nil.
    private func drumNote(for inputNote: UInt8) -> UInt8? {
        guard isDrumMode else { return nil }
        return drumMap.voice(forKey: inputNote)?.gmNote
    }

    /// 여러 메시지를 순서대로 소리로 낸다.
    public func handle(_ messages: [MIDIMessage]) {
        for message in messages {
            handle(message)
        }
    }

    private func handle(_ message: MIDIMessage) {
        switch message {
        case let .noteOn(channel, note, velocity):
            let playedNote = drumNote(for: note)
            // 드럼 모드인데 배정 안 된 건반이면 소리 내지 않는다.
            guard !isDrumMode || playedNote != nil else { return }
            sampler.startNote(playedNote ?? note, withVelocity: velocity, onChannel: channel)
        case let .noteOff(channel, note, _):
            let playedNote = drumNote(for: note)
            guard !isDrumMode || playedNote != nil else { return }
            sampler.stopNote(playedNote ?? note, onChannel: channel)
        case let .controlChange(channel, controller, value):
            sampler.sendController(controller, withValue: value, onChannel: channel)
        case let .programChange(_, program):
            // 키보드의 음색 전환(Program Change) 버튼 → GM 악기 교체.
            // DLS 사운드뱅크에선 sendProgramChange보다 악기를 다시 로드하는 편이 확실하다.
            loadInstrument(GMInstrument(program: program))
        case let .pitchBend(channel, value):
            sampler.sendPitchBend(value, onChannel: channel)
        case let .channelAftertouch(channel, pressure):
            sampler.sendPressure(pressure, onChannel: channel)
        case let .polyAftertouch(channel, note, pressure):
            sampler.sendPressure(forKey: note, withValue: pressure, onChannel: channel)
        }
    }

    /// 마우스/터치로 드럼 패드 하나를 눌러 소리 낸다(건반 없이). 드럼 모드가 아니면 먼저 전환한다.
    /// GUI의 드럼 패드 그리드에서 쓴다.
    public func triggerDrumPad(_ voice: DrumVoice, velocity: UInt8 = 100) {
        if !isDrumMode {
            loadInstrument(.drumKit)
        }
        let note = voice.gmNote
        let channel: UInt8 = 9 // GM 표준 드럼 채널(10번, 0-based로 9)
        sampler.startNote(note, withVelocity: velocity, onChannel: channel)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.padTriggerDuration) { [weak self] in
            self?.sampler.stopNote(note, onChannel: channel)
        }
    }
}
