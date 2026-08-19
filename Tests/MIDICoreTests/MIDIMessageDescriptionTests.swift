import XCTest
@testable import MIDICore

final class MIDIMessageDescriptionTests: XCTestCase {

    func testNoteOnShowsChannelAsOneBasedAndIncludesNoteName() {
        let text = describe(.noteOn(channel: 0, note: 60, velocity: 100))
        XCTAssertEqual(text, "Note ON  - channel: 1, note: 60 (C4), velocity: 100")
    }

    func testNoteOffIncludesNoteName() {
        let text = describe(.noteOff(channel: 9, note: 36, velocity: 0))
        XCTAssertEqual(text, "Note OFF - channel: 10, note: 36 (C2)")
    }

    func testControlChange() {
        let text = describe(.controlChange(channel: 0, controller: 64, value: 127))
        XCTAssertEqual(text, "Control Change - channel: 1, controller: 64, value: 127")
    }

    func testProgramChange() {
        let text = describe(.programChange(channel: 0, program: 24))
        XCTAssertEqual(text, "Program Change - channel: 1, program: 24")
    }
}
