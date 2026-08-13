// 바이트 스트림을 MIDI 메시지 배열로 해석하는 순수 함수.
//
// 이전 구현의 한계를 두 가지 고친다.
//  1) 한 패킷(바이트 배열)에 메시지가 여러 개 담겨도 처음부터 끝까지 훑어 전부 해석한다.
//     (예전엔 첫 3바이트만 읽어 동시 화음/빠른 연주에서 뒤 메시지를 버렸다.)
//  2) running status(직전과 같은 status 바이트를 생략하고 데이터만 보내는 관례)를 처리한다.

/// 시스템 실시간 메시지의 시작(0xF8). 이 이상은 언제든 끼어들 수 있는 1바이트 메시지다.
private let systemRealTimeStart: UInt8 = 0xF8
/// System Exclusive 시작/끝.
private let sysExStart: UInt8 = 0xF0
private let sysExEnd: UInt8 = 0xF7

/// 주어진 바이트들을 해석해 채널 보이스 메시지 목록을 돌려준다.
/// 해석할 수 없거나 이 프로젝트에서 다루지 않는 메시지(SysEx, 시스템 메시지 등)는 건너뛴다.
public func parseMIDIMessages(_ bytes: [UInt8]) -> [MIDIMessage] {
    var messages: [MIDIMessage] = []
    // running status: 마지막으로 본 채널 보이스 status 바이트. 데이터만 올 때 재사용한다.
    var runningStatus: UInt8?
    var index = 0

    while index < bytes.count {
        let byte = bytes[index]
        let status: UInt8

        if byte >= 0x80 {
            // status 바이트다.
            if byte >= systemRealTimeStart {
                // 시스템 실시간(0xF8~0xFF): 1바이트뿐이고 running status를 건드리지 않는다. 무시.
                index += 1
                continue
            }
            if byte == sysExStart {
                // SysEx: 0xF7 만날 때까지 통째로 건너뛴다. 시스템 메시지는 running status를 취소한다.
                index += 1
                while index < bytes.count && bytes[index] != sysExEnd {
                    index += 1
                }
                if index < bytes.count { index += 1 } // 종료 바이트 0xF7 소비
                runningStatus = nil
                continue
            }
            // 0xF8+와 0xF0은 위에서 처리했으니 여기 남는 status는 0x80~0xF7.
            if byte >= 0xF0 {
                // 시스템 커먼(0xF1~0xF7): 다루지 않지만 running status는 취소한다.
                runningStatus = nil
                index += 1
                continue
            }
            // 남은 0x80~0xEF는 채널 보이스 status.
            status = byte
            runningStatus = byte
            index += 1
        } else {
            // 데이터 바이트가 먼저 왔다 → running status 사용.
            guard let rs = runningStatus else {
                // 참조할 status가 없다. 길 잃은 데이터 바이트. 건너뛴다.
                index += 1
                continue
            }
            status = rs
            // index는 그대로 둔다. 이 위치부터 데이터가 시작된다.
        }

        let type = status & 0xF0
        let channel = status & 0x0F
        let need = MIDIStatus.dataByteCount(forType: type)

        // 데이터 바이트가 모자라면(패킷이 중간에 끊김) 더 파싱하지 않는다.
        guard index + need <= bytes.count else { break }

        let data1 = bytes[index]
        let data2 = need == 2 ? bytes[index + 1] : 0
        index += need

        if let message = makeMessage(type: type, channel: channel, data1: data1, data2: data2) {
            messages.append(message)
        }
    }

    return messages
}

/// status 종류와 데이터 바이트로 실제 메시지 값을 만든다.
private func makeMessage(type: UInt8, channel: UInt8, data1: UInt8, data2: UInt8) -> MIDIMessage? {
    switch type {
    case MIDIStatus.noteOn where data2 > 0:
        return .noteOn(channel: channel, note: data1, velocity: data2)
    case MIDIStatus.noteOn:
        // velocity 0인 Note On은 관례상 Note Off.
        return .noteOff(channel: channel, note: data1, velocity: 0)
    case MIDIStatus.noteOff:
        return .noteOff(channel: channel, note: data1, velocity: data2)
    case MIDIStatus.controlChange:
        return .controlChange(channel: channel, controller: data1, value: data2)
    case MIDIStatus.programChange:
        return .programChange(channel: channel, program: data1)
    case MIDIStatus.pitchBend:
        // 14비트: data1이 하위 7비트(LSB), data2가 상위 7비트(MSB).
        let value = UInt16(data1) | (UInt16(data2) << 7)
        return .pitchBend(channel: channel, value: value)
    case MIDIStatus.channelAftertouch:
        return .channelAftertouch(channel: channel, pressure: data1)
    case MIDIStatus.polyAftertouch:
        return .polyAftertouch(channel: channel, note: data1, pressure: data2)
    default:
        return nil
    }
}
