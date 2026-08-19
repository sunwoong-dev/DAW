import Foundation
import Combine
import MIDICore
import DAWEngine

/// 화면(SwiftUI)에서 구독하는 앱 전체 상태.
/// `MIDIListener`/`Synth`(DAWEngine)를 감싸서 화면이 쓰기 좋은 형태로 바꿔준다.
///
/// - Note: `MIDIListener.onMessages`는 CoreMIDI 콜백 스레드에서 불린다. 소리는
///   그 스레드에서 바로 내되(실시간성 유지), `@Published` 갱신은 `DispatchQueue.main`으로
///   넘긴다 — SwiftUI는 메인 스레드 밖에서 상태를 바꾸면 안 된다.
final class AppState: ObservableObject {
    @Published private(set) var pressedNotes: Set<UInt8> = []
    @Published private(set) var logLines: [String] = []
    @Published private(set) var currentInstrument: GMInstrument = .acousticGrandPiano
    @Published private(set) var isDrumMode = false
    @Published private(set) var connectedDeviceNames: [String] = []

    private let synth = Synth()
    private let listener = MIDIListener()

    private static let maxLogLines = 300

    init() {
        listener.onMessages = { [weak self] messages in
            guard let self else { return }
            self.synth.handle(messages)
            DispatchQueue.main.async {
                self.apply(messages)
            }
        }
        connectedDeviceNames = listener.connectedDeviceNames
        currentInstrument = synth.currentInstrument
    }

    private func apply(_ messages: [MIDIMessage]) {
        for message in messages {
            appendLog(describe(message))
            switch message {
            case let .noteOn(_, note, _):
                pressedNotes.insert(note)
            case let .noteOff(_, note, _):
                pressedNotes.remove(note)
            case .programChange:
                // 키보드 Program Change 버튼으로도 악기가 바뀌므로 화면 상태를 맞춘다.
                syncInstrumentState()
            default:
                break
            }
        }
    }

    private func appendLog(_ line: String) {
        logLines.append(line)
        if logLines.count > Self.maxLogLines {
            logLines.removeFirst(logLines.count - Self.maxLogLines)
        }
    }

    private func syncInstrumentState() {
        currentInstrument = synth.currentInstrument
        isDrumMode = synth.isDrumMode
    }

    /// 악기 선택 화면에서 버튼을 눌렀을 때.
    func selectInstrument(_ instrument: GMInstrument) {
        synth.loadInstrument(instrument)
        syncInstrumentState()
        appendLog("[화면] 악기 선택: \(instrument.name)")
    }

    /// 드럼 모드 토글 — 켜져 있으면 피아노로, 꺼져 있으면 드럼 킷으로.
    func toggleDrumMode() {
        selectInstrument(isDrumMode ? .acousticGrandPiano : .drumKit)
    }

    /// 드럼 패드 그리드를 마우스로 눌렀을 때. 드럼 모드가 아니면 먼저 전환한다.
    func triggerDrumPad(_ voice: DrumVoice) {
        synth.triggerDrumPad(voice)
        syncInstrumentState()
        appendLog("[화면] 드럼 패드: \(voice.displayName)")
    }
}
