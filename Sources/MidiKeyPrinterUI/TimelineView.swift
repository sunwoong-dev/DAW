import SwiftUI
import MIDICore

/// 트랙별 가로 레인에 녹음된 클립을 사각형으로 배치해 보여준다.
/// 드래그로 이동, 컨텍스트 메뉴로 자르기(고정 0.5초 단위)/복제.
///
/// 스냅/그리드, 정밀한 가장자리 드래그 트림 같은 다듬기는 이번 "큰 틀" 패스 밖이다.
struct TimelineView: View {
    @EnvironmentObject private var appState: AppState

    private let pixelsPerSecond: CGFloat = 60
    private let laneHeight: CGFloat = 56
    private let laneSpacing: CGFloat = 6
    private let canvasWidth: CGFloat = 4000

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: laneSpacing) {
                    ForEach(appState.project.tracks) { track in
                        TrackLaneView(
                            track: track,
                            pixelsPerSecond: pixelsPerSecond,
                            laneHeight: laneHeight,
                            canvasWidth: canvasWidth
                        )
                    }
                }
                .padding(8)

                Rectangle()
                    .fill(Color.red)
                    .frame(width: 1.5)
                    .frame(height: totalHeight)
                    .offset(x: 8 + CGFloat(appState.playheadTime) * pixelsPerSecond)
            }
        }
    }

    private var totalHeight: CGFloat {
        let count = CGFloat(max(appState.project.tracks.count, 1))
        return count * laneHeight + max(0, count - 1) * laneSpacing + 16
    }
}

private struct TrackLaneView: View {
    let track: Track
    let pixelsPerSecond: CGFloat
    let laneHeight: CGFloat
    let canvasWidth: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.gray.opacity(0.12))
                .frame(width: canvasWidth, height: laneHeight)

            ForEach(track.clips) { clip in
                ClipView(track: track, clip: clip, pixelsPerSecond: pixelsPerSecond, laneHeight: laneHeight)
            }
        }
    }
}

private struct ClipView: View {
    @EnvironmentObject private var appState: AppState
    let track: Track
    let clip: AudioClip
    let pixelsPerSecond: CGFloat
    let laneHeight: CGFloat

    @GestureState private var dragTranslationX: CGFloat = 0

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color.accentColor.opacity(0.75))
            .frame(width: max(6, CGFloat(clip.duration) * pixelsPerSecond), height: laneHeight - 8)
            .overlay(alignment: .topLeading) {
                Text(String(format: "%.1fs", clip.duration))
                    .font(.caption2)
                    .padding(2)
            }
            .offset(
                x: CGFloat(clip.timelineStart) * pixelsPerSecond + dragTranslationX,
                y: 4
            )
            .gesture(
                DragGesture()
                    .updating($dragTranslationX) { value, state, _ in
                        state = value.translation.width
                    }
                    .onEnded { value in
                        let deltaSeconds = Double(value.translation.width / pixelsPerSecond)
                        appState.moveClip(trackID: track.id, clipID: clip.id, to: clip.timelineStart + deltaSeconds)
                    }
            )
            .contextMenu {
                Button("복제") { appState.duplicateClip(trackID: track.id, clipID: clip.id) }
                Button("왼쪽 0.5초 자르기") { appState.trimClipStart(trackID: track.id, clipID: clip.id, by: 0.5) }
                Button("왼쪽 0.5초 복원") { appState.trimClipStart(trackID: track.id, clipID: clip.id, by: -0.5) }
                Button("오른쪽 0.5초 자르기") { appState.trimClipEnd(trackID: track.id, clipID: clip.id, by: -0.5) }
                Button("오른쪽 0.5초 늘리기") { appState.trimClipEnd(trackID: track.id, clipID: clip.id, by: 0.5) }
            }
    }
}
