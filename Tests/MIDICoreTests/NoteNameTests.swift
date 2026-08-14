import XCTest
@testable import MIDICore

final class NoteNameTests: XCTestCase {

    func testMiddleC() {
        // MIDI 60 = 가운데 도 = C4
        XCTAssertEqual(noteName(for: 60), "C4")
    }

    func testSharp() {
        XCTAssertEqual(noteName(for: 61), "C#4")
    }

    func testBelowMiddleC() {
        XCTAssertEqual(noteName(for: 59), "B3")
    }

    func testOctaveBoundary() {
        // 72 = 다음 옥타브 도
        XCTAssertEqual(noteName(for: 72), "C5")
        XCTAssertEqual(noteName(for: 48), "C3")
    }

    func testLowest() {
        // MIDI 0 = C-1
        XCTAssertEqual(noteName(for: 0), "C-1")
    }

    func testHighest() {
        // MIDI 127 = G9
        XCTAssertEqual(noteName(for: 127), "G9")
    }

    func testAConcertPitch() {
        // MIDI 69 = A4 (표준 튜닝 기준음 440Hz)
        XCTAssertEqual(noteName(for: 69), "A4")
    }
}
