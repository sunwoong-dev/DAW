import XCTest
@testable import MIDICore

final class GMInstrumentTests: XCTestCase {

    func testPresetProgramNumbers() {
        // General MIDI 표준 program 번호 확인.
        XCTAssertEqual(GMInstrument.acousticGrandPiano.program, 0)
        XCTAssertEqual(GMInstrument.nylonGuitar.program, 24)
        XCTAssertEqual(GMInstrument.electricBass.program, 33)
        XCTAssertEqual(GMInstrument.violin.program, 40)
        XCTAssertEqual(GMInstrument.cello.program, 42)
        XCTAssertEqual(GMInstrument.trumpet.program, 56)
        XCTAssertEqual(GMInstrument.flute.program, 73)
        XCTAssertEqual(GMInstrument.marimba.program, 12)
        XCTAssertEqual(GMInstrument.timpani.program, 47)
    }

    func testMelodicPresetsAreNotPercussion() {
        XCTAssertFalse(GMInstrument.acousticGrandPiano.usesPercussionBank)
        XCTAssertFalse(GMInstrument.violin.usesPercussionBank)
        XCTAssertFalse(GMInstrument.marimba.usesPercussionBank)
    }

    func testDrumKitUsesPercussionBank() {
        XCTAssertTrue(GMInstrument.drumKit.usesPercussionBank)
    }

    func testCatalogGroupsCoverAllPresets() {
        // 카탈로그는 GUI 악기 선택 화면에서 쓰는 전체 목록이다. 그룹이 비어있으면 안 된다.
        XCTAssertEqual(GMInstrument.catalog.count, 5)
        let allInstruments = GMInstrument.catalog.flatMap(\.instruments)
        XCTAssertTrue(allInstruments.contains(.acousticGrandPiano))
        XCTAssertTrue(allInstruments.contains(.drumKit))
        XCTAssertTrue(allInstruments.contains(.timpani))
    }

    func testArbitraryProgramInit() {
        // 카탈로그에 없는 번호로 만들면 이름이 자동 생성되고 멜로딕 뱅크를 쓴다.
        let inst = GMInstrument(program: 99)
        XCTAssertEqual(inst.program, 99)
        XCTAssertEqual(inst.name, "GM program 99")
        XCTAssertFalse(inst.usesPercussionBank)
    }
}
