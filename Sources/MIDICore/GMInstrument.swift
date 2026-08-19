// General MIDI(GM) 악기 정의.
//
// GM은 program 번호 0~127에 표준 악기를 배정한 규격이다. macOS 내장 사운드뱅크가
// 이 GM을 따르므로, program 번호만 바꾸면 같은 사운드뱅크에서 피아노·기타·베이스
// 등 다른 악기 소리를 낼 수 있다.
//
// 카탈로그는 실제로 쓸 악기(피아노/기타/베이스/드럼)로만 좁혀뒀다. macOS 내장
// 사운드뱅크는 피아노 말고는 음질이 떨어져서, 기타·베이스는 `EffectsChain`(AU 이펙트
// 플러그인 체인)으로 음색을 보완하는 쪽으로 방향을 잡았다 — 바이올린·트럼펫·마림바 등
// 다른 GM 악기는 로드맵에서 뺐다.
//
// 타악기 세트(드럼 킷)는 멜로딕 악기와 달리 별도의 타악 뱅크에 있고,
// 건반마다 다른 타악기 소리가 배정된다(피치가 아니라 소리 종류).

/// 하나의 연주 가능한 악기. GM program 번호와 타악 뱅크 여부를 담는다.
public struct GMInstrument: Equatable {
    /// 사람이 읽을 이름.
    public let name: String
    /// GM program 번호(0~127). 타악 뱅크일 때는 드럼 킷 번호.
    public let program: UInt8
    /// true면 멜로딕이 아니라 타악(드럼 킷) 뱅크에서 로드한다.
    public let usesPercussionBank: Bool

    public init(name: String, program: UInt8, usesPercussionBank: Bool = false) {
        self.name = name
        self.program = program
        self.usesPercussionBank = usesPercussionBank
    }

    /// 카탈로그에 없는 임의의 GM program 번호로 악기를 만든다.
    /// (예: 키보드에서 Program Change로 아무 번호나 들어왔을 때)
    public init(program: UInt8) {
        self.init(name: "GM program \(program)", program: program)
    }
}

// 로드맵 단계별 대표 악기 프리셋. 번호는 General MIDI 표준.
public extension GMInstrument {
    // 1~2단계: 피아노
    static let acousticGrandPiano = GMInstrument(name: "Acoustic Grand Piano", program: 0)

    // 3단계: 밴드 (기타·베이스·드럼)
    static let nylonGuitar = GMInstrument(name: "Acoustic Guitar (nylon)", program: 24)
    static let steelGuitar = GMInstrument(name: "Acoustic Guitar (steel)", program: 25)
    static let electricGuitarClean = GMInstrument(name: "Electric Guitar (clean)", program: 27)
    static let electricGuitarDistortion = GMInstrument(name: "Distortion Guitar", program: 30)
    static let electricBass = GMInstrument(name: "Electric Bass (finger)", program: 33)
    /// 드럼 킷: 타악 뱅크. 건반마다 다른 타악기(킥/스네어/하이햇 등)가 난다.
    static let drumKit = GMInstrument(name: "Drum Kit", program: 0, usesPercussionBank: true)
}

/// 카탈로그를 화면에 그룹으로 나눠 보여주기 위한 묶음. GUI 악기 선택 화면에서 쓴다.
public struct GMInstrumentGroup {
    public let name: String
    public let instruments: [GMInstrument]

    public init(name: String, instruments: [GMInstrument]) {
        self.name = name
        self.instruments = instruments
    }
}

public extension GMInstrument {
    /// 로드맵 단계 순서대로 묶은 카탈로그.
    static let catalog: [GMInstrumentGroup] = [
        GMInstrumentGroup(name: "피아노", instruments: [.acousticGrandPiano]),
        GMInstrumentGroup(name: "밴드", instruments: [
            .nylonGuitar, .steelGuitar, .electricGuitarClean, .electricGuitarDistortion,
            .electricBass, .drumKit,
        ]),
    ]
}
