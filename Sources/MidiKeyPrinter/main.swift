import Foundation
import CoreMIDI

/// 연결된 모든 MIDI 입력 장치(마스터 키보드 포함)에서 오는 이벤트를
/// 받아 노트 온/오프를 콘솔에 출력하는 최소 예제.
final class MIDIListener {
    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()

    init() {
        setupMIDI()
    }

    private func setupMIDI() {
        // MIDI 클라이언트 생성. notifyBlock은 장치 연결/해제 등
        // 시스템 변경 알림을 받을 때 호출됨 (지금은 무시).
        let clientStatus = MIDIClientCreateWithBlock(
            "MidiKeyPrinterClient" as CFString,
            &client
        ) { _ in }
        guard clientStatus == noErr else {
            print("MIDI 클라이언트 생성 실패: \(clientStatus)")
            return
        }

        // 들어오는 MIDI 패킷을 처리할 입력 포트 생성.
        let portStatus = MIDIInputPortCreateWithBlock(
            client,
            "MidiKeyPrinterInputPort" as CFString,
            &inputPort
        ) { [weak self] packetList, _ in
            self?.handle(packetList: packetList)
        }
        guard portStatus == noErr else {
            print("MIDI 입력 포트 생성 실패: \(portStatus)")
            return
        }

        connectAllSources()
    }

    /// 현재 시스템에 연결된 모든 MIDI 소스(키보드 포함)를 입력 포트에 연결.
    private func connectAllSources() {
        let sourceCount = MIDIGetNumberOfSources()
        guard sourceCount > 0 else {
            print("연결된 MIDI 입력 장치가 없습니다. 마스터 키보드를 연결한 뒤 다시 실행해 주세요.")
            return
        }

        for i in 0..<sourceCount {
            let source = MIDIGetSource(i)

            var nameRef: Unmanaged<CFString>?
            MIDIObjectGetStringProperty(source, kMIDIPropertyName, &nameRef)
            let deviceName = nameRef?.takeRetainedValue() as String? ?? "알 수 없는 장치"

            let connectStatus = MIDIPortConnectSource(inputPort, source, nil)
            if connectStatus == noErr {
                print("MIDI 입력 연결됨: \(deviceName)")
            } else {
                print("MIDI 입력 연결 실패 (\(deviceName)): \(connectStatus)")
            }
        }
    }

    private func handle(packetList: UnsafePointer<MIDIPacketList>) {
        var packet = packetList.pointee.packet
        let numPackets = packetList.pointee.numPackets

        for _ in 0..<numPackets {
            let length = Int(packet.length)
            let bytes = withUnsafeBytes(of: packet.data) { rawPtr -> [UInt8] in
                Array(rawPtr.bindMemory(to: UInt8.self).prefix(length))
            }
            parseMIDIBytes(bytes)
            packet = MIDIPacketNext(&packet).pointee
        }
    }

    /// 표준 3바이트 MIDI 메시지(status, data1, data2)를 해석.
    private func parseMIDIBytes(_ bytes: [UInt8]) {
        guard bytes.count >= 3 else { return }

        let status = bytes[0]
        let messageType = status & 0xF0
        let channel = (status & 0x0F) + 1
        let note = bytes[1]
        let velocity = bytes[2]

        switch messageType {
        case 0x90 where velocity > 0:
            print("Note ON  - channel: \(channel), note: \(note), velocity: \(velocity)")
        case 0x80, 0x90: // velocity 0인 Note ON은 관례상 Note OFF로 취급
            print("Note OFF - channel: \(channel), note: \(note)")
        case 0xB0:
            print("Control Change - channel: \(channel), controller: \(note), value: \(velocity)")
        default:
            break
        }
    }
}

let listener = MIDIListener()
print("MIDI 키보드 입력 대기 중... (Ctrl+C로 종료)")
CFRunLoopRun()
