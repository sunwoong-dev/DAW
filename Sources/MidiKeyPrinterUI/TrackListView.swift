import SwiftUI
import MIDICore

/// 트랙 헤더 목록. 트랙 추가/삭제, 이름, 악기, 레코드암/뮤트/솔로, 볼륨을 다룬다.
/// 행을 누르면 그 트랙이 "선택"되어 믹서·이펙트 랙이 그 트랙을 보여준다.
struct TrackListView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showingInstrumentPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("트랙")
                    .font(.headline)
                Spacer()
                Button {
                    appState.addTrack()
                } label: {
                    Image(systemName: "plus")
                }
                .help("트랙 추가")
            }
            .padding([.top, .horizontal])

            List {
                ForEach(appState.project.tracks) { track in
                    TrackRowView(
                        track: track,
                        isSelected: track.id == appState.selectedTrackID,
                        onSelect: { appState.selectTrack(track.id) },
                        onInstrumentTap: {
                            appState.selectTrack(track.id)
                            showingInstrumentPicker = true
                        }
                    )
                    .listRowBackground(
                        track.id == appState.selectedTrackID ? Color.accentColor.opacity(0.15) : Color.clear
                    )
                }
                .onDelete { offsets in
                    for index in offsets {
                        appState.removeTrack(appState.project.tracks[index].id)
                    }
                }
            }
        }
        .frame(minWidth: 260)
        .sheet(isPresented: $showingInstrumentPicker) {
            VStack {
                Text("악기 선택")
                    .font(.headline)
                    .padding(.top)
                InstrumentPickerView(
                    currentInstrument: selectedTrack?.instrument ?? .acousticGrandPiano,
                    onSelect: { instrument in
                        appState.selectInstrument(instrument)
                        showingInstrumentPicker = false
                    }
                )
                Button("닫기") { showingInstrumentPicker = false }
                    .padding(.bottom)
            }
            .frame(width: 420, height: 420)
        }
    }

    private var selectedTrack: Track? {
        appState.project.tracks.first { $0.id == appState.selectedTrackID }
    }
}

private struct TrackRowView: View {
    @EnvironmentObject private var appState: AppState
    let track: Track
    let isSelected: Bool
    let onSelect: () -> Void
    let onInstrumentTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(track.name)
                    .fontWeight(isSelected ? .semibold : .regular)
                Spacer()
                Button {
                    appState.armTrack(track.isArmed ? nil : track.id)
                } label: {
                    Image(systemName: track.isArmed ? "record.circle.fill" : "record.circle")
                        .foregroundStyle(track.isArmed ? .red : .secondary)
                }
                .buttonStyle(.plain)
                .help("레코드 암 — 라이브 입력을 이 트랙으로")
            }

            Button(track.instrument.name) { onInstrumentTap() }
                .buttonStyle(.bordered)
                .font(.caption)

            HStack(spacing: 6) {
                Toggle("M", isOn: Binding(
                    get: { track.isMuted },
                    set: { _ in appState.toggleMute(trackID: track.id) }
                ))
                .toggleStyle(.button)
                .tint(.orange)

                Toggle("S", isOn: Binding(
                    get: { track.isSoloed },
                    set: { _ in appState.toggleSolo(trackID: track.id) }
                ))
                .toggleStyle(.button)
                .tint(.yellow)

                Slider(
                    value: Binding(
                        get: { Double(track.volume) },
                        set: { appState.setVolume(Float($0), trackID: track.id) }
                    ),
                    in: 0...1.5
                )
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
    }
}
