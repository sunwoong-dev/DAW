// MIDICore — 순수 MIDI 로직 모듈.
// CoreMIDI/AVFoundation 같은 Apple 전용 프레임워크에 의존하지 않는다.
// 덕분에 Mac이 아니어도(그리고 CoreMIDI 없이도) 이 타깃만 컴파일·테스트할 수 있다.

/// 해석이 끝난 MIDI 메시지. 원시 바이트 대신 의미 있는 값으로 표현한다.
///
/// channel은 프로토콜 원본 그대로 0~15로 저장한다.
/// 사람이 보는 1~16 표기는 출력 단계에서 +1 해서 만든다.
public enum MIDIMessage: Equatable {
    /// 건반 눌림. velocity 0~127.
    case noteOn(channel: UInt8, note: UInt8, velocity: UInt8)
    /// 건반 뗌. velocity는 release velocity(보통 무시).
    /// velocity 0인 Note On도 관례상 이 케이스로 정규화한다.
    case noteOff(channel: UInt8, note: UInt8, velocity: UInt8)
    /// 컨트롤 체인지. 모듈레이션(CC1), 볼륨(CC7), 서스테인 페달(CC64) 등.
    case controlChange(channel: UInt8, controller: UInt8, value: UInt8)
    /// 음색 변경.
    case programChange(channel: UInt8, program: UInt8)
    /// 피치 휠. 14비트 값 0~16383, 가운데(벤딩 없음)가 8192.
    case pitchBend(channel: UInt8, value: UInt16)
    /// 채널 전체 압력(aftertouch).
    case channelAftertouch(channel: UInt8, pressure: UInt8)
    /// 건반별 압력(polyphonic aftertouch).
    case polyAftertouch(channel: UInt8, note: UInt8, pressure: UInt8)
}

/// 채널 보이스 메시지의 상위 4비트(status & 0xF0)별 상수.
/// 매직 넘버 대신 의미를 남긴다.
enum MIDIStatus {
    static let noteOff: UInt8 = 0x80
    static let noteOn: UInt8 = 0x90
    static let polyAftertouch: UInt8 = 0xA0
    static let controlChange: UInt8 = 0xB0
    static let programChange: UInt8 = 0xC0
    static let channelAftertouch: UInt8 = 0xD0
    static let pitchBend: UInt8 = 0xE0

    /// 해당 채널 보이스 메시지가 뒤에 요구하는 데이터 바이트 수(1 또는 2).
    /// programChange/channelAftertouch만 1바이트, 나머지는 2바이트.
    static func dataByteCount(forType type: UInt8) -> Int {
        switch type {
        case programChange, channelAftertouch:
            return 1
        default:
            return 2
        }
    }
}
