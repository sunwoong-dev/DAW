import Foundation

/// 트랙 하나. 악기 하나를 물고, 그 위에 녹음된 오디오 클립들을 타임라인에 늘어놓는다.
public struct Track: Identifiable, Equatable {
    public let id: UUID
    public var name: String
    public var instrument: GMInstrument
    /// 0.0(무음)~1.0(원래 크기). 그 이상도 허용(부스트).
    public var volume: Float
    /// -1.0(왼쪽)~1.0(오른쪽), 0이 가운데.
    public var pan: Float
    public var isMuted: Bool
    public var isSoloed: Bool
    /// 켜져 있으면 라이브 MIDI 입력이 이 트랙으로 들어가 발음·녹음된다. 한 번에 하나만 켜진다
    /// (`ProjectEngine.armTrack`이 보장).
    public var isArmed: Bool
    public var clips: [AudioClip]

    public init(
        id: UUID = UUID(),
        name: String,
        instrument: GMInstrument,
        volume: Float = 1.0,
        pan: Float = 0.0,
        isMuted: Bool = false,
        isSoloed: Bool = false,
        isArmed: Bool = false,
        clips: [AudioClip] = []
    ) {
        self.id = id
        self.name = name
        self.instrument = instrument
        self.volume = volume
        self.pan = pan
        self.isMuted = isMuted
        self.isSoloed = isSoloed
        self.isArmed = isArmed
        self.clips = clips
    }
}
