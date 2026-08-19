import SwiftUI
import DAWEngine

/// 재생/녹음/정지 버튼과 재생헤드 시간. 템포 표시도 여기.
struct TransportBarView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        HStack(spacing: 12) {
            Button {
                appState.togglePlay()
            } label: {
                Image(systemName: appState.transportState == .playing ? "pause.fill" : "play.fill")
            }
            .disabled(appState.transportState == .recording)

            Button {
                appState.toggleRecord()
            } label: {
                Image(systemName: "record.circle")
                    .foregroundStyle(appState.transportState == .recording ? .red : .primary)
            }
            .disabled(appState.transportState == .playing)

            Button("정지") {
                appState.stopTransport()
            }
            .disabled(appState.transportState == .stopped)

            Text(formattedTime(appState.playheadTime))
                .monospacedDigit()
                .foregroundStyle(.secondary)

            Spacer()

            Text(String(format: "%.0f BPM", appState.project.tempoBPM))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private func formattedTime(_ time: TimeInterval) -> String {
        let totalTenths = Int((time * 10).rounded())
        let minutes = totalTenths / 600
        let seconds = (totalTenths / 10) % 60
        let tenths = totalTenths % 10
        return String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    }
}
