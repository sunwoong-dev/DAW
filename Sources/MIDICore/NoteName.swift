// MIDI 노트 번호를 사람이 읽는 음이름으로 바꾸는 순수 로직.

/// 한 옥타브 12음의 이름(샤프 표기 기준).
private let pitchClassNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

/// MIDI 노트 번호(0~127)를 음이름 + 옥타브로 바꾼다. 예: 60 → "C4", 61 → "C#4".
///
/// 기준: MIDI 60 = 가운데 도 = C4 ("middle C = C4", 과학적 음높이 표기).
/// 이 기준에서 MIDI 0 = C-1, 127 = G9.
public func noteName(for note: UInt8) -> String {
    let pitchClass = Int(note) % 12
    // 12로 나눈 몫에서 1을 빼면 옥타브. (60/12=5, 5-1=4 → C4)
    let octave = Int(note) / 12 - 1
    return "\(pitchClassNames[pitchClass])\(octave)"
}
