import SwiftUI
import MIDICore

/// 트랙별 채널 스트립(볼륨/팬/뮤트/솔로). 스트립을 누르면 그 트랙이 선택되어
/// "이펙트" 탭이 그 트랙의 체인을 보여준다.
struct MixerView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(appState.project.tracks) { track in
                    ChannelStripView(track: track, isSelected: track.id == appState.selectedTrackID)
                        .onTapGesture { appState.selectTrack(track.id) }
                }
            }
            .padding()
        }
    }
}

private struct ChannelStripView: View {
    @EnvironmentObject private var appState: AppState
    let track: Track
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 8) {
            Text(track.name)
                .font(.caption)
                .lineLimit(1)

            VStack(alignment: .leading, spacing: 2) {
                Text("팬").font(.caption2).foregroundStyle(.secondary)
                Slider(
                    value: Binding(
                        get: { Double(track.pan) },
                        set: { appState.setPan(Float($0), trackID: track.id) }
                    ),
                    in: -1...1
                )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("볼륨").font(.caption2).foregroundStyle(.secondary)
                Slider(
                    value: Binding(
                        get: { Double(track.volume) },
                        set: { appState.setVolume(Float($0), trackID: track.id) }
                    ),
                    in: 0...1.5
                )
            }

            HStack(spacing: 4) {
                Button("M") { appState.toggleMute(trackID: track.id) }
                    .tint(track.isMuted ? .orange : nil)
                Button("S") { appState.toggleSolo(trackID: track.id) }
                    .tint(track.isSoloed ? .yellow : nil)
            }
            .buttonStyle(.bordered)
            .font(.caption2)
        }
        .padding(8)
        .frame(width: 120)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2)
        )
    }
}
