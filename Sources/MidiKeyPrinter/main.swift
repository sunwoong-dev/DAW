import Foundation
import MIDICore

/// 해석된 MIDI 메시지를 사람이 읽을 한 줄로 바꾼다.
/// channel은 0~15로 들어오므로 화면에는 +1 해서 1~16으로 보여준다.
func describe(_ message: MIDIMessage) -> String {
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

let synth = Synth()
let listener = MIDIListener()
// 받은 메시지를 콘솔에 출력하고, 동시에 신디사이저로 소리를 낸다.
listener.onMessages = { messages in
    for message in messages {
        print(describe(message))
    }
    synth.handle(messages)
}

print("MIDI 키보드 입력 대기 중... (Ctrl+C로 종료)")
CFRunLoopRun()
