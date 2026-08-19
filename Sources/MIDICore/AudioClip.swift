import Foundation

/// 트랙에 녹음된 오디오 파일 한 조각을 타임라인 위에 놓은 것.
///
/// 실제 오디오 데이터는 `fileURL`이 가리키는 파일에 있고, 이 구조체는 그 파일의
/// 어느 구간(`sourceOffset`부터 `duration`만큼)을 타임라인의 어느 위치(`timelineStart`)에
/// 놓을지만 기록한다. 자르기(trim)는 파일을 건드리지 않고 이 숫자들만 바꾸는 식으로 구현한다
/// (필름 편집처럼 원본은 그대로 두고 "보여줄 구간"만 조정).
public struct AudioClip: Identifiable, Equatable {
    public let id: UUID
    public var fileURL: URL
    /// 타임라인상 시작 시각(초).
    public var timelineStart: TimeInterval
    /// 원본 파일 안에서 재생을 시작할 위치(초). 왼쪽을 잘라내면 커진다.
    public var sourceOffset: TimeInterval
    /// 재생 길이(초).
    public var duration: TimeInterval

    public init(
        id: UUID = UUID(),
        fileURL: URL,
        timelineStart: TimeInterval,
        sourceOffset: TimeInterval = 0,
        duration: TimeInterval
    ) {
        self.id = id
        self.fileURL = fileURL
        self.timelineStart = max(0, timelineStart)
        self.sourceOffset = max(0, sourceOffset)
        self.duration = max(0, duration)
    }

    public var timelineEnd: TimeInterval { timelineStart + duration }

    /// 타임라인 위치만 옮긴다(드래그 이동). 원본 파일 구간은 그대로.
    public func moved(to newStart: TimeInterval) -> AudioClip {
        var copy = self
        copy.timelineStart = max(0, newStart)
        return copy
    }

    /// 왼쪽 가장자리를 `delta`초만큼 옮겨서 자른다(오른쪽 끝은 고정).
    /// delta > 0: 앞부분을 더 잘라냄(길이 줄어듦). delta < 0: 이미 잘린 부분을 되살림(길이 늘어남).
    /// 원본 파일 시작(offset 0)보다 앞으로는 못 간다 — 자동으로 그 지점에서 멈춘다.
    public func trimmingStart(by delta: TimeInterval) -> AudioClip {
        let clampedDelta = max(delta, -sourceOffset)
        var copy = self
        copy.timelineStart = timelineStart + clampedDelta
        copy.sourceOffset = sourceOffset + clampedDelta
        copy.duration = max(0, duration - clampedDelta)
        return copy
    }

    /// 오른쪽 가장자리를 `delta`초만큼 옮겨서 자른다(왼쪽 끝은 고정). delta < 0이면 짧아진다.
    public func trimmingEnd(by delta: TimeInterval) -> AudioClip {
        var copy = self
        copy.duration = max(0, duration + delta)
        return copy
    }

    /// 같은 파일 구간을 새 위치에 복제한다(새 id 발급).
    public func duplicated(atNewStart newStart: TimeInterval) -> AudioClip {
        AudioClip(id: UUID(), fileURL: fileURL, timelineStart: newStart, sourceOffset: sourceOffset, duration: duration)
    }
}
