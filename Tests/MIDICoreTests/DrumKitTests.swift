import XCTest
@testable import MIDICore

final class DrumKitTests: XCTestCase {

    func testGMDrumNoteNumbers() {
        // General MIDI 드럼맵 표준 note 번호.
        XCTAssertEqual(DrumVoice.kick.gmNote, 36)
        XCTAssertEqual(DrumVoice.snare.gmNote, 38)
        XCTAssertEqual(DrumVoice.closedHiHat.gmNote, 42)
        XCTAssertEqual(DrumVoice.floorTom.gmNote, 43)
        XCTAssertEqual(DrumVoice.crash1.gmNote, 49)
        XCTAssertEqual(DrumVoice.ride.gmNote, 51)
        XCTAssertEqual(DrumVoice.chinaCymbal.gmNote, 52)
    }

    func testStandardMapKeys() {
        // 기본 배치: C4(60)=발베이스, D4(62)=스네어, E4(64)=하이햇.
        XCTAssertEqual(DrumMap.standard.voice(forKey: 60), .kick)
        XCTAssertEqual(DrumMap.standard.voice(forKey: 62), .snare)
        XCTAssertEqual(DrumMap.standard.voice(forKey: 64), .closedHiHat)
        XCTAssertEqual(DrumMap.standard.voice(forKey: 76), .chinaCymbal)
    }

    func testUnmappedKeyReturnsNil() {
        // 배치되지 않은 건반은 nil (드럼 모드에서 소리 안 남).
        XCTAssertNil(DrumMap.standard.voice(forKey: 30))
        XCTAssertNil(DrumMap.standard.voice(forKey: 61)) // C#4, 배치 안 함
    }

    func testEntriesAreSortedByNote() {
        let entries = DrumMap.standard.entries
        XCTAssertEqual(entries.count, 10)
        XCTAssertEqual(entries.first?.note, 60)
        XCTAssertEqual(entries.first?.voice, .kick)
        XCTAssertEqual(entries.last?.note, 76)
        XCTAssertEqual(entries.last?.voice, .chinaCymbal)
        // 오름차순 정렬 확인.
        let notes = entries.map(\.note)
        XCTAssertEqual(notes, notes.sorted())
    }

    func testCustomMap() {
        // 원하는 대로 배치를 바꿔 끼울 수 있다.
        let custom = DrumMap([100: .kick, 101: .snare])
        XCTAssertEqual(custom.voice(forKey: 100), .kick)
        XCTAssertEqual(custom.voice(forKey: 101), .snare)
        XCTAssertNil(custom.voice(forKey: 60))
    }
}
