import Foundation
import AVFoundation
import MIDICore

/// 트랙 하나의 오디오 그래프. 라이브 발음(샘플러+이펙트) + 클립 재생 + 녹음을 한데 묶는다.
/// `ProjectEngine`이 공유 `AVAudioEngine`에 트랙 수만큼 붙여 관리한다.
///
/// 그래프 모양:
/// ```
/// sampler → effectsChain → trackMixer(볼륨/팬) ┐
/// player(클립 재생)          ─────────────────┴→ destination(프로젝트 메인 믹서)
/// ```
/// 녹음은 `trackMixer`에 탭을 달아서 뜬다 — 이펙트까지 통과한 소리 그대로 파일에 남으므로,
/// 재생할 땐 `player`가 그 파일을 그대로 틀기만 하면 된다(샘플러/이펙트 다시 안 거침,
/// 안 그러면 이펙트가 두 번 걸림).
public final class TrackEngine {
    private let engine: AVAudioEngine
    private let sampler = AVAudioUnitSampler()
    private let player = AVAudioPlayerNode()
    private let trackMixer = AVAudioMixerNode()
    public let effectsChain: EffectsChain

    public private(set) var instrument: GMInstrument
    private var isDrumMode: Bool
    public var drumMap = DrumMap.standard

    private var recordingFile: AVAudioFile?

    public var volume: Float {
        get { trackMixer.outputVolume }
        set { trackMixer.outputVolume = newValue }
    }

    public var pan: Float {
        get { trackMixer.pan }
        set { trackMixer.pan = newValue }
    }

    public init(engine: AVAudioEngine, instrument: GMInstrument, connectTo destination: AVAudioNode) {
        self.engine = engine
        self.instrument = instrument
        self.isDrumMode = instrument.usesPercussionBank

        // 트랙 추가는 엔진이 이미 돌고 있는 중에도 일어날 수 있어(두 번째 트랙부터),
        // attach/connect 동안은 잠깐 멈춘다 — `EffectsChain.reconnect()`와 같은 이유.
        let wasRunning = engine.isRunning
        if wasRunning { engine.pause() }

        engine.attach(sampler)
        engine.attach(player)
        engine.attach(trackMixer)
        engine.connect(player, to: trackMixer, format: nil)
        engine.connect(trackMixer, to: destination, format: nil)

        if wasRunning { try? engine.start() }

        // EffectsChain.activate()가 자체적으로 pause/resume 하므로 위 블록 밖에서 호출한다.
        effectsChain = EffectsChain(engine: engine, source: sampler, destination: trackMixer)
        effectsChain.activate()

        loadInstrument(instrument)
    }

    /// 트랙이 삭제될 때 호출 — 이 트랙의 노드를 전부 엔진에서 뗀다.
    /// `effectsChain.detachAll()`이 자체적으로 pause/resume 한 사이클 돌고 나면,
    /// 나머지(player/trackMixer/sampler 자체) 정리를 위해 한 사이클 더 돈다 —
    /// 중첩 pause를 피하려고 일부러 순차로 나눴다.
    public func detachFromEngine() {
        effectsChain.detachAll()

        let wasRunning = engine.isRunning
        if wasRunning { engine.pause() }
        engine.disconnectNodeOutput(player)
        engine.disconnectNodeOutput(trackMixer)
        engine.detach(sampler)
        engine.detach(player)
        engine.detach(trackMixer)
        if wasRunning { try? engine.start() }
    }

    // MARK: - 악기

    public func loadInstrument(_ instrument: GMInstrument) {
        guard GMSoundBank.isAvailable else {
            print("내장 사운드뱅크를 찾지 못했습니다: \(GMSoundBank.systemPath)")
            return
        }
        do {
            try GMSoundBank.load(instrument, into: sampler)
            self.instrument = instrument
            self.isDrumMode = instrument.usesPercussionBank
        } catch {
            print("악기 로드 실패(\(instrument.name)): \(error)")
        }
    }

    // MARK: - 라이브 입력

    private func drumNote(for inputNote: UInt8) -> UInt8? {
        guard isDrumMode else { return nil }
        return drumMap.voice(forKey: inputNote)?.gmNote
    }

    /// 라이브 MIDI 메시지 하나를 소리로 낸다. `ProjectEngine`이 armed 트랙에만 흘려보낸다.
    public func handle(_ message: MIDIMessage) {
        switch message {
        case let .noteOn(channel, note, velocity):
            let playedNote = drumNote(for: note)
            guard !isDrumMode || playedNote != nil else { return }
            sampler.startNote(playedNote ?? note, withVelocity: velocity, onChannel: channel)
        case let .noteOff(channel, note, _):
            let playedNote = drumNote(for: note)
            guard !isDrumMode || playedNote != nil else { return }
            sampler.stopNote(playedNote ?? note, onChannel: channel)
        case let .controlChange(channel, controller, value):
            sampler.sendController(controller, withValue: value, onChannel: channel)
        case .programChange:
            break // 트랙 악기는 화면에서 명시적으로 바꾼다 — 라이브 Program Change로는 안 바꾼다.
        case let .pitchBend(channel, value):
            sampler.sendPitchBend(value, onChannel: channel)
        case let .channelAftertouch(channel, pressure):
            sampler.sendPressure(pressure, onChannel: channel)
        case let .polyAftertouch(channel, note, pressure):
            sampler.sendPressure(forKey: note, withValue: pressure, onChannel: channel)
        }
    }

    /// 마우스/터치로 드럼 패드 하나를 눌러 소리 낸다(건반 없이). 드럼 모드가 아니면 먼저 전환한다.
    public func triggerDrumPad(_ voice: DrumVoice, velocity: UInt8 = 100) {
        if !isDrumMode {
            loadInstrument(.drumKit)
        }
        let channel: UInt8 = 9 // GM 표준 드럼 채널(10번, 0-based로 9)
        handle(.noteOn(channel: channel, note: voice.gmNote, velocity: velocity))
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.padTriggerDuration) { [weak self] in
            self?.handle(.noteOff(channel: channel, note: voice.gmNote, velocity: 0))
        }
    }

    private static let padTriggerDuration: TimeInterval = 0.3

    // MARK: - 녹음

    /// 트랙 출력(이펙트 통과분)을 파일로 받아 적기 시작한다.
    public func startRecording(to fileURL: URL) {
        let format = trackMixer.outputFormat(forBus: 0)
        guard let file = try? AVAudioFile(forWriting: fileURL, settings: format.settings) else {
            print("녹음 파일 생성 실패: \(fileURL)")
            return
        }
        recordingFile = file
        trackMixer.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            try? self?.recordingFile?.write(from: buffer)
        }
    }

    /// 녹음을 멈추고 `timelineStart` 위치의 클립으로 돌려준다. 아무 소리도 안 났으면 nil.
    public func stopRecording(timelineStart: TimeInterval) -> AudioClip? {
        trackMixer.removeTap(onBus: 0)
        defer { recordingFile = nil }
        guard let file = recordingFile, file.length > 0 else { return nil }
        let duration = Double(file.length) / file.processingFormat.sampleRate
        return AudioClip(fileURL: file.url, timelineStart: timelineStart, sourceOffset: 0, duration: duration)
    }

    // MARK: - 클립 재생

    /// 클립의 트림된 구간을 `time`(nil이면 지금 바로)에 재생하도록 스케줄한다.
    public func scheduleClip(_ clip: AudioClip, at time: AVAudioTime?) {
        guard let file = try? AVAudioFile(forReading: clip.fileURL) else { return }
        let sampleRate = file.processingFormat.sampleRate
        let startFrame = AVAudioFramePosition(clip.sourceOffset * sampleRate)
        let frameCount = AVAudioFrameCount(clip.duration * sampleRate)
        guard frameCount > 0 else { return }
        player.scheduleSegment(file, startingFrame: startFrame, frameCount: frameCount, at: time)
    }

    public func startPlayback() {
        if !player.isPlaying { player.play() }
    }

    public func stopPlayback() {
        player.stop()
    }
}
