import Foundation
import AVFoundation
import MIDICore

/// GUI가 쓰는 최상위 오디오 엔진. 공유 `AVAudioEngine` 하나에 트랙별 `TrackEngine`을 붙여
/// 관리하고, `Transport`로 재생/녹음 타이밍을 맞추고, 라이브 MIDI 입력을 "레코드 암"된
/// 트랙 하나로 라우팅한다(한 번에 하나만 armed — 키보드가 하나뿐이므로).
public final class ProjectEngine {
    private let engine = AVAudioEngine()
    private var trackEngines: [UUID: TrackEngine] = [:]
    private var armedTrackID: UUID?
    public let transport = Transport()

    public init() {
        do {
            try engine.start()
        } catch {
            print("오디오 엔진 시작 실패: \(error)")
        }
    }

    // MARK: - 트랙

    @discardableResult
    public func addTrack(id: UUID, instrument: GMInstrument) -> TrackEngine {
        let trackEngine = TrackEngine(engine: engine, instrument: instrument, connectTo: engine.mainMixerNode)
        trackEngines[id] = trackEngine
        return trackEngine
    }

    public func removeTrack(id: UUID) {
        guard let trackEngine = trackEngines.removeValue(forKey: id) else { return }
        trackEngine.detachFromEngine()
        if armedTrackID == id { armedTrackID = nil }
    }

    public func trackEngine(for id: UUID) -> TrackEngine? {
        trackEngines[id]
    }

    /// 라이브 입력을 받을 트랙을 정한다. nil이면 아무 트랙도 라이브 연주를 안 받는다.
    public func armTrack(_ id: UUID?) {
        armedTrackID = id
    }

    // MARK: - 라이브 입력

    /// `MIDIListener.onMessages`에 그대로 연결해 쓴다.
    public func handleLiveInput(_ messages: [MIDIMessage]) {
        guard let armedTrackID, let trackEngine = trackEngines[armedTrackID] else { return }
        for message in messages {
            trackEngine.handle(message)
        }
    }

    // MARK: - 녹음

    public func startRecordingArmedTrack(to fileURL: URL) {
        guard let armedTrackID, let trackEngine = trackEngines[armedTrackID] else { return }
        trackEngine.startRecording(to: fileURL)
        transport.record()
    }

    /// 녹음을 멈추고 만들어진 클립을 돌려준다. 모델(`Project.tracks`)에 붙이는 건 호출부 몫.
    @discardableResult
    public func stopRecordingArmedTrack() -> (trackID: UUID, clip: AudioClip)? {
        defer { transport.stop() }
        guard let armedTrackID, let trackEngine = trackEngines[armedTrackID] else { return nil }
        guard let clip = trackEngine.stopRecording(timelineStart: transport.currentTime) else { return nil }
        return (armedTrackID, clip)
    }

    // MARK: - 재생

    /// 지금 재생헤드 위치부터 각 트랙의 클립을 스케줄해 재생을 시작한다.
    ///
    /// - Note: 재생헤드가 클립 중간(`timelineStart < 재생헤드 < timelineEnd`)에서 시작하는
    ///   경우는 아직 처리하지 않는다 — 그 클립은 다음에 처음부터 재생될 때만 들린다.
    ///   트림해서 이어 재생하는 건 후속 작업.
    public func startPlayback(tracks: [Track]) {
        let startTime = transport.currentTime
        for track in tracks {
            guard let trackEngine = trackEngines[track.id] else { continue }
            trackEngine.startPlayback()
            for clip in track.clips where clip.timelineStart >= startTime {
                let secondsFromNow = clip.timelineStart - startTime
                trackEngine.scheduleClip(clip, at: transport.audioTime(secondsFromNow: secondsFromNow))
            }
        }
        transport.play(from: startTime)
    }

    public func stopPlayback() {
        for trackEngine in trackEngines.values {
            trackEngine.stopPlayback()
        }
        transport.stop()
    }
}
