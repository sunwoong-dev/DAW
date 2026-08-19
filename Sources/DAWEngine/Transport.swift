import Foundation
import AVFoundation
import Darwin

/// 재생/녹음 상태 머신. "언제" 재생/녹음할지 시간만 계산하고, 실제로 어떻게 소리를
/// 내고 받아 적는지는 모른다(그건 `TrackEngine`/`ProjectEngine` 몫) — 책임을 나눠서
/// Transport 자체는 오디오 그래프를 몰라도 되게 한다.
public final class Transport {
    public enum State: Equatable {
        case stopped
        case playing
        case recording
    }

    public private(set) var state: State = .stopped
    /// 상태가 바뀔 때마다 알림(재생/녹음 버튼 강조 등 화면 갱신용).
    public var onStateChange: ((State) -> Void)?

    /// 정지된 상태에서의 재생헤드 위치(초). 다음 재생은 여기서부터 이어진다.
    private var stoppedPlayheadTime: TimeInterval = 0
    private var runStartHostTime: UInt64?
    private var runStartTimelineTime: TimeInterval = 0

    public init() {}

    /// 지금 재생헤드 위치(초). 재생/녹음 중이면 흐른 시간만큼 계속 앞으로 간다.
    public var currentTime: TimeInterval {
        guard state != .stopped, let runStartHostTime else { return stoppedPlayheadTime }
        let elapsedTicks = mach_absolute_time() - runStartHostTime
        return runStartTimelineTime + AVAudioTime.seconds(forHostTime: elapsedTicks)
    }

    /// 지금 이 순간을 기준으로 `secondsFromNow` 뒤를 가리키는 `AVAudioTime`.
    /// `TrackEngine.scheduleClip(at:)`에 그대로 넘겨 쓴다.
    public func audioTime(secondsFromNow: TimeInterval) -> AVAudioTime {
        let delayTicks = AVAudioTime.hostTime(forSeconds: max(0, secondsFromNow))
        return AVAudioTime(hostTime: mach_absolute_time() + delayTicks)
    }

    public func play(from time: TimeInterval? = nil) {
        begin(.playing, from: time)
    }

    public func record(from time: TimeInterval? = nil) {
        begin(.recording, from: time)
    }

    public func stop() {
        stoppedPlayheadTime = currentTime
        runStartHostTime = nil
        state = .stopped
        onStateChange?(state)
    }

    private func begin(_ newState: State, from time: TimeInterval?) {
        runStartTimelineTime = time ?? stoppedPlayheadTime
        runStartHostTime = mach_absolute_time()
        state = newState
        onStateChange?(state)
    }
}
