// 드럼(타악) 매핑 로직.
//
// 드럼은 음정이 아니라 "어느 건반 = 어느 타악기"가 중요하다.
// General MIDI 타악 뱅크에서는 note 번호마다 타악기가 정해져 있다(GM 드럼맵).
// 여기서는 사용자가 편하게 배치할 수 있도록, 입력 건반을 원하는 타악기로 다시 매핑한다.
//   입력 note → (DrumMap) → DrumVoice.gmNote → 샘플러 발음

/// 하나의 타악기 소리. gmNote는 General MIDI 타악 뱅크에서 이 소리가 배정된 note 번호다.
public enum DrumVoice: CaseIterable, Hashable {
    case kick          // 발 베이스(베이스 드럼)
    case snare         // 스네어
    case closedHiHat   // 닫은 하이햇
    case pedalHiHat    // 페달 하이햇
    case openHiHat     // 열린 하이햇
    case highTom       // 하이탐
    case lowTom        // 로우탐
    case floorTom      // 베이스탐(플로어탐)
    case crash1        // 크래시 1
    case crash2        // 크래시 2
    case ride          // 라이드
    case chinaCymbal   // 차이나 크래시
    case splash        // 스플래시

    /// General MIDI 드럼맵상의 note 번호. 타악 뱅크에서 이 번호를 울리면 해당 소리가 난다.
    public var gmNote: UInt8 {
        switch self {
        case .kick:        return 36
        case .snare:       return 38
        case .closedHiHat: return 42
        case .pedalHiHat:  return 44
        case .openHiHat:   return 46
        case .highTom:     return 50
        case .lowTom:      return 45
        case .floorTom:    return 43
        case .crash1:      return 49
        case .crash2:      return 57
        case .ride:        return 51
        case .chinaCymbal: return 52
        case .splash:      return 55
        }
    }

    /// 콘솔 표시용 이름.
    public var displayName: String {
        switch self {
        case .kick:        return "발베이스"
        case .snare:       return "스네어"
        case .closedHiHat: return "하이햇(닫음)"
        case .pedalHiHat:  return "하이햇(페달)"
        case .openHiHat:   return "하이햇(열림)"
        case .highTom:     return "하이탐"
        case .lowTom:      return "로우탐"
        case .floorTom:    return "베이스탐"
        case .crash1:      return "크래시1"
        case .crash2:      return "크래시2"
        case .ride:        return "라이드"
        case .chinaCymbal: return "차이나크래시"
        case .splash:      return "스플래시"
        }
    }
}

/// (입력 건반, 타악기) 한 쌍. GUI 패드 그리드가 `ForEach`로 순회할 수 있도록 구조체로 둔다.
public struct DrumPadAssignment: Hashable {
    public let note: UInt8
    public let voice: DrumVoice
}

/// 입력 건반 note를 타악기로 잇는 매핑. 사용자가 원하는 대로 배치를 바꿀 수 있다.
public struct DrumMap {
    /// [입력 note: 타악기]
    private let mapping: [UInt8: DrumVoice]

    public init(_ mapping: [UInt8: DrumVoice]) {
        self.mapping = mapping
    }

    /// 주어진 입력 note에 배정된 타악기를 돌려준다. 배정 안 된 건반이면 nil.
    public func voice(forKey note: UInt8) -> DrumVoice? {
        mapping[note]
    }

    /// (입력 건반, 타악기) 전체 목록을 건반 번호 순으로 돌려준다. GUI 패드 그리드에서 쓴다.
    public var entries: [DrumPadAssignment] {
        mapping.sorted { $0.key < $1.key }.map { DrumPadAssignment(note: $0.key, voice: $0.value) }
    }

    /// 기본 배치. C4(60)부터 흰 건반을 따라 사용자가 요청한 순서로 깐다.
    ///   C4 발베이스, D4 스네어, E4 하이햇, F4 하이탐, G4 로우탐, A4 베이스탐,
    ///   B4 크래시1, C5 크래시2, D5 라이드, E5 차이나크래시
    public static let standard = DrumMap([
        60: .kick,
        62: .snare,
        64: .closedHiHat,
        65: .highTom,
        67: .lowTom,
        69: .floorTom,
        71: .crash1,
        72: .crash2,
        74: .ride,
        76: .chinaCymbal,
    ])
}
