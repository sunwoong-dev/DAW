import Foundation
import CoreMIDI
import MIDICore

/// 연결된 모든 MIDI 입력 장치(마스터 키보드 포함)에서 오는 이벤트를 받아
/// 해석한 MIDIMessage를 콜백으로 흘려보낸다.
///
/// 이 타입은 CoreMIDI 입력만 담당한다. 받은 메시지를 화면에 출력할지,
/// 소리로 낼지는 바깥에서 `onMessages` 클로저를 붙여 정한다.
/// (출력·신디를 갈아끼우기 쉽게 입력과 처리를 분리한다.)
///
/// CLI(`MidiKeyPrinter`)와 GUI(`MidiKeyPrinterUI`)가 이 타입을 공유해서 쓴다.
///
/// - Note: `onMessages`는 CoreMIDI의 내부 콜백 스레드에서 호출된다(메인 스레드 아님).
///   화면(SwiftUI)을 갱신할 때는 받는 쪽에서 메인 스레드로 넘겨야 한다.
public final class MIDIListener {
    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()

    /// 해석된 메시지가 도착할 때마다 호출된다. 한 패킷에서 여러 개가 나올 수 있다.
    public var onMessages: (([MIDIMessage]) -> Void)?
    /// 연결된 MIDI 입력 장치 이름들. GUI에서 상태 표시용으로 쓴다.
    public private(set) var connectedDeviceNames: [String] = []

    public init() {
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
                connectedDeviceNames.append(deviceName)
                print("MIDI 입력 연결됨: \(deviceName)")
            } else {
                print("MIDI 입력 연결 실패 (\(deviceName)): \(connectStatus)")
            }
        }
    }

    /// 도착한 패킷 리스트를 순회하며 각 패킷의 바이트를 파서로 넘긴다.
    private func handle(packetList: UnsafePointer<MIDIPacketList>) {
        var packet = packetList.pointee.packet
        let numPackets = packetList.pointee.numPackets

        for _ in 0..<numPackets {
            let length = Int(packet.length)
            let bytes = withUnsafeBytes(of: packet.data) { rawPtr -> [UInt8] in
                Array(rawPtr.bindMemory(to: UInt8.self).prefix(length))
            }
            let messages = parseMIDIMessages(bytes)
            if !messages.isEmpty {
                onMessages?(messages)
            }
            packet = MIDIPacketNext(&packet).pointee
        }
    }
}
