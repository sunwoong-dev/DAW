import XCTest
@testable import MIDICore

final class GMInstrumentTests: XCTestCase {

    func testPresetProgramNumbers() {
        // General MIDI 표준 program 번호 확인.
        XCTAssertEqual(GMInstrument.acousticGrandPiano.program, 0)
        XCTAssertEqual(GMInstrument.nylonGuitar.program, 24)
        XCTAssertEqual(GMInstrument.steelGuitar.program, 25)
        XCTAssertEqual(GMInstrument.electricGuitarClean.program, 27)
        XCTAssertEqual(GMInstrument.electricGuitarDistortion.program, 30)
        XCTAssertEqual(GMInstrument.electricBass.program, 33)
    }

    func testMelodicPresetsAreNotPercussion() {
        XCTAssertFalse(GMInstrument.acousticGrandPiano.usesPercussionBank)
        XCTAssertFalse(GMInstrument.electricGuitarDistortion.usesPercussionBank)
        XCTAssertFalse(GMInstrument.electricBass.usesPercussionBank)
    }

    func testDrumKitUsesPercussionBank() {
        XCTAssertTrue(GMInstrument.drumKit.usesPercussionBank)
    }

    func testCatalogGroupsCoverAllPresets() {
        // 카탈로그는 GUI 악기 선택 화면에서 쓰는 전체 목록이다(피아노/기타/베이스/드럼으로 좁혀둠).
        XCTAssertEqual(GMInstrument.catalog.count, 2)
        let allInstruments = GMInstrument.catalog.flatMap(\.instruments)
        XCTAssertTrue(allInstruments.contains(.acousticGrandPiano))
        XCTAssertTrue(allInstruments.contains(.drumKit))
        XCTAssertTrue(allInstruments.contains(.electricGuitarDistortion))
    }

    func testArbitraryProgramInit() {
        // 카탈로그에 없는 번호로 만들면 이름이 자동 생성되고 멜로딕 뱅크를 쓴다.
        let inst = GMInstrument(program: 99)
        XCTAssertEqual(inst.program, 99)
        XCTAssertEqual(inst.name, "GM program 99")
        XCTAssertFalse(inst.usesPercussionBank)
    }
}
