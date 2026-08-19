import SwiftUI
import MIDICore

/// 메인 창. 위쪽에 상태 표시줄, 가운데 건반, 아래쪽에 악기 선택·드럼 패드·로그를 탭으로 나눠 보여준다.
///
/// 큐베이스/로직/에이블톤 같은 트랙·타임라인·믹서는 아직 없다.
/// (`ROADMAP.md`의 GUI 로드맵 참고 — 지금은 "건반+악기 전환+드럼 패드"까지만 범위.)
struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider()
            PianoKeyboardView(pressedNotes: appState.pressedNotes)
                .frame(height: 140)
            Divider()
            TabView {
                InstrumentPickerView(
                    currentInstrument: appState.currentInstrument,
                    onSelect: appState.selectInstrument
                )
                .tabItem { Text("악기") }

                DrumPadView(onTrigger: appState.triggerDrumPad)
                    .tabItem { Text("드럼 패드") }

                LogView(lines: appState.logLines)
                    .tabItem { Text("MIDI 로그") }
            }
        }
    }

    private var statusBar: some View {
        HStack {
            Label(
                appState.connectedDeviceNames.isEmpty
                    ? "연결된 MIDI 장치 없음"
                    : appState.connectedDeviceNames.joined(separator: ", "),
                systemImage: appState.connectedDeviceNames.isEmpty ? "pianokeys.inverse" : "pianokeys"
            )
            Spacer()
            Text(appState.currentInstrument.name)
                .fontWeight(.semibold)
            Button(appState.isDrumMode ? "드럼 모드 끄기" : "드럼 모드 켜기") {
                appState.toggleDrumMode()
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }
}
