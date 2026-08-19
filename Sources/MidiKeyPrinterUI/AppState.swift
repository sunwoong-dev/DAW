import Foundation
import Combine
import AVFoundation
import MIDICore
import DAWEngine

/// 이펙트 랙 화면에서 보여줄 체인 안의 유닛 하나. `AVAudioUnit`은 참조 타입이라
/// `ObjectIdentifier`로 식별한다(같은 이름 플러그인을 여러 개 걸 수도 있으므로 이름만으론 부족).
struct EffectUnitDisplay: Identifiable {
    let id: ObjectIdentifier
    let name: String
    let audioUnit: AVAudioUnit
}

/// 화면(SwiftUI)에서 구독하는 앱 전체 상태.
///
/// `Project`(트랙·클립 모델)와 `ProjectEngine`(오디오 그래프·전송)을 함께 들고, 화면이
/// 쓰기 좋은 형태로 이어준다. 모델을 바꿀 때마다(볼륨, 악기, 클립 위치 등) 대응하는
/// 엔진 쪽 상태도 같이 맞춰준다 — 둘이 따로 놀지 않게 이 클래스가 유일한 창구가 된다.
///
/// - Note: `MIDIListener.onMessages`는 CoreMIDI 콜백 스레드에서 불린다. 소리는
///   그 스레드에서 바로 내되(실시간성 유지), `@Published` 갱신은 `DispatchQueue.main`으로
///   넘긴다 — SwiftUI는 메인 스레드 밖에서 상태를 바꾸면 안 된다.
final class AppState: ObservableObject {
    @Published private(set) var project = Project()
    @Published var selectedTrackID: UUID?
    @Published private(set) var transportState: Transport.State = .stopped
    @Published private(set) var playheadTime: TimeInterval = 0
    @Published private(set) var pressedNotes: Set<UInt8> = []
    @Published private(set) var logLines: [String] = []
    @Published private(set) var connectedDeviceNames: [String] = []
    /// 선택된 트랙의 이펙트 체인 내용. 선택 트랙을 바꾸면 그 트랙 체인으로 자동 갱신된다.
    @Published private(set) var effectUnits: [EffectUnitDisplay] = []

    private let projectEngine = ProjectEngine()
    private let listener = MIDIListener()
    private var playheadTimer: Timer?

    private static let maxLogLines = 300

    init() {
        listener.onMessages = { [weak self] messages in
            guard let self else { return }
            self.projectEngine.handleLiveInput(messages)
            DispatchQueue.main.async {
                self.apply(messages)
            }
        }
        connectedDeviceNames = listener.connectedDeviceNames

        projectEngine.transport.onStateChange = { [weak self] state in
            DispatchQueue.main.async { self?.transportState = state }
        }

        addTrack(instrument: .acousticGrandPiano) // 시작할 때 트랙 하나는 있어야 바로 연주 가능
        startPlayheadTimer()
    }

    deinit {
        playheadTimer?.invalidate()
    }

    private func apply(_ messages: [MIDIMessage]) {
        for message in messages {
            appendLog(describe(message))
            switch message {
            case let .noteOn(_, note, _):
                pressedNotes.insert(note)
            case let .noteOff(_, note, _):
                pressedNotes.remove(note)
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

    private func startPlayheadTimer() {
        playheadTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.playheadTime = self.projectEngine.transport.currentTime
        }
    }

    // MARK: - 트랙

    @discardableResult
    func addTrack(instrument: GMInstrument = .acousticGrandPiano) -> UUID {
        let track = Track(name: "트랙 \(project.tracks.count + 1)", instrument: instrument)
        project.tracks.append(track)
        projectEngine.addTrack(id: track.id, instrument: instrument)

        if selectedTrackID == nil { selectedTrackID = track.id }
        if !project.tracks.contains(where: { $0.isArmed }) { armTrack(track.id) }

        refreshEffectUnits()
        appendLog("[화면] 트랙 추가: \(track.name)")
        return track.id
    }

    func removeTrack(_ id: UUID) {
        guard let track = project.tracks.first(where: { $0.id == id }) else { return }
        project.tracks.removeAll { $0.id == id }
        projectEngine.removeTrack(id: id)

        if selectedTrackID == id { selectedTrackID = project.tracks.first?.id }
        if track.isArmed { armTrack(project.tracks.first?.id) }

        refreshEffectUnits()
        appendLog("[화면] 트랙 삭제: \(track.name)")
    }

    func selectTrack(_ id: UUID) {
        selectedTrackID = id
        refreshEffectUnits()
    }

    /// 라이브 MIDI 입력(건반/드럼패드)을 받을 트랙을 정한다. 한 번에 하나만 armed.
    func armTrack(_ id: UUID?) {
        for index in project.tracks.indices {
            project.tracks[index].isArmed = (project.tracks[index].id == id)
        }
        projectEngine.armTrack(id)
    }

    /// 선택된 트랙의 악기를 바꾼다.
    func selectInstrument(_ instrument: GMInstrument) {
        guard let id = selectedTrackID, let index = trackIndex(id) else { return }
        project.tracks[index].instrument = instrument
        projectEngine.trackEngine(for: id)?.loadInstrument(instrument)
        refreshEffectUnits()
        appendLog("[화면] 악기 선택(\(project.tracks[index].name)): \(instrument.name)")
    }

    func setVolume(_ value: Float, trackID: UUID) {
        guard let index = trackIndex(trackID) else { return }
        project.tracks[index].volume = value
        syncTrackAudioState()
    }

    func setPan(_ value: Float, trackID: UUID) {
        guard let index = trackIndex(trackID) else { return }
        project.tracks[index].pan = value
        projectEngine.trackEngine(for: trackID)?.pan = value
    }

    func toggleMute(trackID: UUID) {
        guard let index = trackIndex(trackID) else { return }
        project.tracks[index].isMuted.toggle()
        syncTrackAudioState()
    }

    func toggleSolo(trackID: UUID) {
        guard let index = trackIndex(trackID) else { return }
        project.tracks[index].isSoloed.toggle()
        syncTrackAudioState()
    }

    /// 뮤트/솔로/볼륨을 실제 오디오 볼륨에 반영한다. 솔로된 트랙이 하나라도 있으면
    /// 나머지는 전부 무음 처리(뮤트 여부와 무관하게).
    private func syncTrackAudioState() {
        let anySoloed = project.tracks.contains { $0.isSoloed }
        for track in project.tracks {
            let audible = !track.isMuted && (!anySoloed || track.isSoloed)
            projectEngine.trackEngine(for: track.id)?.volume = audible ? track.volume : 0
        }
    }

    private func trackIndex(_ id: UUID) -> Int? {
        project.tracks.firstIndex { $0.id == id }
    }

    // MARK: - 라이브 연주 (armed 트랙 대상)

    func triggerDrumPad(_ voice: DrumVoice) {
        guard let armedTrack = project.tracks.first(where: { $0.isArmed }),
              let trackEngine = projectEngine.trackEngine(for: armedTrack.id) else {
            appendLog("[화면] 드럼 패드 무시됨 — armed 트랙 없음")
            return
        }
        trackEngine.triggerDrumPad(voice)
        if let index = trackIndex(armedTrack.id) {
            project.tracks[index].instrument = trackEngine.instrument
        }
        refreshEffectUnits()
        appendLog("[화면] 드럼 패드: \(voice.displayName)")
    }

    // MARK: - 트랜스포트

    func togglePlay() {
        if transportState == .playing {
            projectEngine.stopPlayback()
        } else {
            projectEngine.startPlayback(tracks: project.tracks)
        }
    }

    func toggleRecord() {
        if transportState == .recording {
            finishRecording()
        } else {
            projectEngine.startRecordingArmedTrack(to: Self.newRecordingFileURL())
        }
    }

    func stopTransport() {
        switch transportState {
        case .recording:
            finishRecording()
        case .playing:
            projectEngine.stopPlayback()
        case .stopped:
            break
        }
    }

    private func finishRecording() {
        guard let (trackID, clip) = projectEngine.stopRecordingArmedTrack(),
              let index = trackIndex(trackID) else { return }
        project.tracks[index].clips.append(clip)
        appendLog("[화면] 녹음 완료(\(project.tracks[index].name)): \(String(format: "%.1f", clip.duration))초")
    }

    private static func newRecordingFileURL() -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("MidiKeyPrinterRecordings")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("\(UUID().uuidString).caf")
    }

    // MARK: - 클립 편집

    func moveClip(trackID: UUID, clipID: UUID, to newStart: TimeInterval) {
        updateClip(trackID: trackID, clipID: clipID) { $0.moved(to: newStart) }
    }

    func trimClipStart(trackID: UUID, clipID: UUID, by delta: TimeInterval) {
        updateClip(trackID: trackID, clipID: clipID) { $0.trimmingStart(by: delta) }
    }

    func trimClipEnd(trackID: UUID, clipID: UUID, by delta: TimeInterval) {
        updateClip(trackID: trackID, clipID: clipID) { $0.trimmingEnd(by: delta) }
    }

    func duplicateClip(trackID: UUID, clipID: UUID) {
        guard let tIndex = trackIndex(trackID),
              let clip = project.tracks[tIndex].clips.first(where: { $0.id == clipID }) else { return }
        project.tracks[tIndex].clips.append(clip.duplicated(atNewStart: clip.timelineEnd))
    }

    private func updateClip(trackID: UUID, clipID: UUID, transform: (AudioClip) -> AudioClip) {
        guard let tIndex = trackIndex(trackID),
              let cIndex = project.tracks[tIndex].clips.firstIndex(where: { $0.id == clipID }) else { return }
        project.tracks[tIndex].clips[cIndex] = transform(project.tracks[tIndex].clips[cIndex])
    }

    // MARK: - 이펙트 랙 (선택된 트랙 기준)

    func availablePlugins() -> [AudioUnitPluginInfo] {
        EffectsChain.availablePlugins()
    }

    func addEffect(_ plugin: AudioUnitPluginInfo) {
        guard let id = selectedTrackID, let trackEngine = projectEngine.trackEngine(for: id) else { return }
        trackEngine.effectsChain.addEffect(plugin) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                self.refreshEffectUnits()
                self.appendLog("[화면] 이펙트 추가: \(plugin.name)")
            case let .failure(error):
                self.appendLog("[화면] 이펙트 로드 실패(\(plugin.name)): \(error)")
            }
        }
    }

    func removeEffect(at index: Int) {
        guard let id = selectedTrackID, let trackEngine = projectEngine.trackEngine(for: id) else { return }
        trackEngine.effectsChain.removeEffect(at: index)
        refreshEffectUnits()
    }

    func moveEffect(from oldIndex: Int, to newIndex: Int) {
        guard let id = selectedTrackID, let trackEngine = projectEngine.trackEngine(for: id) else { return }
        trackEngine.effectsChain.moveEffect(from: oldIndex, to: newIndex)
        refreshEffectUnits()
    }

    private func refreshEffectUnits() {
        guard let id = selectedTrackID, let trackEngine = projectEngine.trackEngine(for: id) else {
            effectUnits = []
            return
        }
        effectUnits = trackEngine.effectsChain.units.map {
            EffectUnitDisplay(
                id: ObjectIdentifier($0),
                name: $0.auAudioUnit.audioUnitName ?? "이펙트",
                audioUnit: $0
            )
        }
    }
}
