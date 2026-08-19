import Foundation

/// 트랙 여러 개를 담는 프로젝트 전체. 지금은 메모리 위 상태일 뿐 — 저장/불러오기는 아직 없다.
public struct Project: Equatable {
    public var name: String
    public var tempoBPM: Double
    public var tracks: [Track]

    public init(name: String = "새 프로젝트", tempoBPM: Double = 120, tracks: [Track] = []) {
        self.name = name
        self.tempoBPM = tempoBPM
        self.tracks = tracks
    }
}
