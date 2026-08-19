// 해석된 MIDIMessage를 사람이 읽을 한 줄로 바꾸는 순수 함수.
// CLI 콘솔 출력과 GUI 로그 패널이 이 함수 하나를 같이 쓴다.

/// channel은 0~15로 들어오므로 화면에는 +1 해서 1~16으로 보여준다.
public func describe(_ message: MIDIMessage) -> String {
    switch message {
    case let .noteOn(channel, note, velocity):
        return "Note ON  - channel: \(channel + 1), note: \(note) (\(noteName(for: note))), velocity: \(velocity)"
    case let .noteOff(channel, note, _):
        return "Note OFF - channel: \(channel + 1), note: \(note) (\(noteName(for: note)))"
    case let .controlChange(channel, controller, value):
        return "Control Change - channel: \(channel + 1), controller: \(controller), value: \(value)"
    case let .programChange(channel, program):
        return "Program Change - channel: \(channel + 1), program: \(program)"
    case let .pitchBend(channel, value):
        return "Pitch Bend - channel: \(channel + 1), value: \(value)"
    case let .channelAftertouch(channel, pressure):
        return "Aftertouch - channel: \(channel + 1), pressure: \(pressure)"
    case let .polyAftertouch(channel, note, pressure):
        return "Poly Aftertouch - channel: \(channel + 1), note: \(note), pressure: \(pressure)"
    }
}
