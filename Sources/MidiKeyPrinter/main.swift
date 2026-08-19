import Foundation
import MIDICore
import DAWEngine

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
