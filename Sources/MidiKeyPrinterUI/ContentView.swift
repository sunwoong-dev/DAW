import SwiftUI
import MIDICore

/// 메인 창. 위에서부터 상태 표시줄 → 트랜스포트 → (트랙 목록 + 타임라인) → 탭
/// (믹서/이펙트/라이브 연주/드럼 패드/로그) 순서로 쌓는다.
///
/// 라이브 연주(피아노 건반·드럼 패드)는 "레코드 암"된 트랙 하나로 들어간다.
/// 믹서/이펙트는 "선택된" 트랙 하나를 보여준다 — 이 둘은 서로 다른 트랙일 수 있다
/// (예: 3번 트랙을 들으며 만지고 있지만, 지금 녹음은 1번 트랙에 들어가는 상황).
struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider()
            TransportBarView()
            Divider()
            HStack(spacing: 0) {
                TrackListView()
                Divider()
                TimelineView()
            }
            .frame(minHeight: 220)
            Divider()
            TabView {
                MixerView()
                    .tabItem { Text("믹서") }

                EffectsRackView()
                    .tabItem { Text("이펙트") }

                livePerformanceView
                    .tabItem { Text("라이브 연주") }

                DrumPadView(onTrigger: appState.triggerDrumPad)
                    .tabItem { Text("드럼 패드") }

                LogView(lines: appState.logLines)
                    .tabItem { Text("MIDI 로그") }
            }
        }
    }

    /// 피아노 건반 + 악기 선택 — 둘 다 "선택된" 트랙 기준(라이브 입력이 실제로 들어가는
    /// 곳은 레코드 암 트랙이지만, 악기를 바꾸는 화면은 선택 트랙을 따른다).
    private var livePerformanceView: some View {
        VStack(spacing: 0) {
            PianoKeyboardView(pressedNotes: appState.pressedNotes)
                .frame(height: 140)
            Divider()
            InstrumentPickerView(
                currentInstrument: selectedInstrument,
                onSelect: appState.selectInstrument
            )
        }
    }

    private var selectedInstrument: GMInstrument {
        appState.project.tracks.first { $0.id == appState.selectedTrackID }?.instrument ?? .acousticGrandPiano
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
            if let armedTrack = appState.project.tracks.first(where: { $0.isArmed }) {
                Text("레코드 암: \(armedTrack.name)")
                    .foregroundStyle(.red)
            } else {
                Text("레코드 암: 없음")
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}
