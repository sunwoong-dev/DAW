import Foundation
import AVFoundation

/// macOS 내장 General MIDI 사운드뱅크 로딩. `Synth`(CLI, 단일 라이브 연주)와
/// `TrackEngine`(GUI, 트랙별 발음)이 둘 다 이 규칙으로 악기를 로드하므로,
/// 경로·뱅크 상수·로딩 절차를 여기 한 곳에만 둔다.
public enum GMSoundBank {
    /// macOS에 기본 포함된 General MIDI 사운드뱅크(.dls) 경로.
    /// 오래전부터 이 위치에 있었지만 OS 구성에 따라 없을 수도 있다.
    public static let systemPath =
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls"

    // 뱅크 번호. (AudioToolbox의 kAUSampler_* 상수 값과 동일)
    // 멜로딕 악기와 타악(드럼) 악기는 서로 다른 뱅크에서 로드한다.
    public static let melodicBankMSB: UInt8 = 0x79     // kAUSampler_DefaultMelodicBankMSB
    public static let percussionBankMSB: UInt8 = 0x78  // kAUSampler_DefaultPercussionBankMSB
    public static let defaultBankLSB: UInt8 = 0x00

    /// 시스템에 사운드뱅크 파일이 있는지.
    public static var isAvailable: Bool {
        FileManager.default.fileExists(atPath: URL(fileURLWithPath: systemPath).path)
    }

    /// 주어진 샘플러에 GM 악기 하나를 로드한다. 사운드뱅크가 없으면 던진다(호출부가 안내 처리).
    public static func load(_ instrument: GMInstrument, into sampler: AVAudioUnitSampler) throws {
        let url = URL(fileURLWithPath: systemPath)
        let bankMSB = instrument.usesPercussionBank ? percussionBankMSB : melodicBankMSB
        try sampler.loadSoundBankInstrument(
            at: url,
            program: instrument.program,
            bankMSB: bankMSB,
            bankLSB: defaultBankLSB
        )
    }
}
