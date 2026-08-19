import XCTest
@testable import MIDICore

final class AudioClipTests: XCTestCase {

    private let fileURL = URL(fileURLWithPath: "/tmp/take1.caf")

    private func makeClip() -> AudioClip {
        AudioClip(fileURL: fileURL, timelineStart: 10, sourceOffset: 2, duration: 5)
    }

    func testMovedChangesOnlyTimelineStart() {
        let moved = makeClip().moved(to: 20)
        XCTAssertEqual(moved.timelineStart, 20)
        XCTAssertEqual(moved.sourceOffset, 2)
        XCTAssertEqual(moved.duration, 5)
    }

    func testMovedClampsToZero() {
        let moved = makeClip().moved(to: -3)
        XCTAssertEqual(moved.timelineStart, 0)
    }

    func testTrimmingStartShrinksFromLeft() {
        // 왼쪽에서 1초 더 잘라냄: 시작점 뒤로, sourceOffset 증가, 길이 감소. 오른쪽 끝은 고정.
        let original = makeClip()
        let trimmed = original.trimmingStart(by: 1)
        XCTAssertEqual(trimmed.timelineStart, 11)
        XCTAssertEqual(trimmed.sourceOffset, 3)
        XCTAssertEqual(trimmed.duration, 4)
        XCTAssertEqual(trimmed.timelineEnd, original.timelineEnd)
    }

    func testTrimmingStartClampsAtSourceBeginning() {
        // sourceOffset(2)보다 많이 되돌리려 하면 원본 파일 시작(0)에서 멈춘다.
        let trimmed = makeClip().trimmingStart(by: -10)
        XCTAssertEqual(trimmed.sourceOffset, 0)
        XCTAssertEqual(trimmed.timelineStart, 8) // 10 - 2
        XCTAssertEqual(trimmed.duration, 7) // 5 + 2
    }

    func testTrimmingEndShrinksFromRight() {
        let trimmed = makeClip().trimmingEnd(by: -2)
        XCTAssertEqual(trimmed.duration, 3)
        XCTAssertEqual(trimmed.timelineStart, 10) // 왼쪽 끝은 고정
        XCTAssertEqual(trimmed.sourceOffset, 2)
    }

    func testTrimmingEndNeverGoesNegative() {
        let trimmed = makeClip().trimmingEnd(by: -100)
        XCTAssertEqual(trimmed.duration, 0)
    }

    func testDuplicatedGetsNewIdSameFileSegment() {
        let original = makeClip()
        let copy = original.duplicated(atNewStart: 30)
        XCTAssertNotEqual(copy.id, original.id)
        XCTAssertEqual(copy.fileURL, original.fileURL)
        XCTAssertEqual(copy.sourceOffset, original.sourceOffset)
        XCTAssertEqual(copy.duration, original.duration)
        XCTAssertEqual(copy.timelineStart, 30)
    }

    func testTimelineEndIsStartPlusDuration() {
        XCTAssertEqual(makeClip().timelineEnd, 15)
    }
}
