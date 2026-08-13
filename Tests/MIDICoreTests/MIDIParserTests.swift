import XCTest
@testable import MIDICore

final class MIDIParserTests: XCTestCase {

    // MARK: 기본 메시지

    func testNoteOn() {
        // 0x90=Note On 채널1, note 60, velocity 100
        let result = parseMIDIMessages([0x90, 60, 100])
        XCTAssertEqual(result, [.noteOn(channel: 0, note: 60, velocity: 100)])
    }

    func testNoteOff() {
        let result = parseMIDIMessages([0x80, 60, 64])
        XCTAssertEqual(result, [.noteOff(channel: 0, note: 60, velocity: 64)])
    }

    func testNoteOnWithZeroVelocityIsNoteOff() {
        // velocity 0인 Note On은 관례상 Note Off로 정규화한다.
        let result = parseMIDIMessages([0x90, 60, 0])
        XCTAssertEqual(result, [.noteOff(channel: 0, note: 60, velocity: 0)])
    }

    func testChannelIsPreservedRaw() {
        // status 0x95 → 채널 5(0-based)
        let result = parseMIDIMessages([0x95, 60, 100])
        XCTAssertEqual(result, [.noteOn(channel: 5, note: 60, velocity: 100)])
    }

    // MARK: 핵심 버그 수정 1 — 한 스트림에 메시지 여러 개

    func testMultipleMessagesInOneStream() {
        // 도·미·솔 세 Note On이 한 패킷에 담긴 화음. 예전엔 첫 하나만 읽고 버렸다.
        let result = parseMIDIMessages([
            0x90, 60, 100,
            0x90, 64, 100,
            0x90, 67, 100
        ])
        XCTAssertEqual(result, [
            .noteOn(channel: 0, note: 60, velocity: 100),
            .noteOn(channel: 0, note: 64, velocity: 100),
            .noteOn(channel: 0, note: 67, velocity: 100)
        ])
    }

    // MARK: 핵심 버그 수정 2 — running status

    func testRunningStatus() {
        // 첫 status(0x90) 이후 status 생략, 데이터 쌍만 이어지는 화음.
        let result = parseMIDIMessages([
            0x90, 60, 100,
                  64, 100,
                  67, 100
        ])
        XCTAssertEqual(result, [
            .noteOn(channel: 0, note: 60, velocity: 100),
            .noteOn(channel: 0, note: 64, velocity: 100),
            .noteOn(channel: 0, note: 67, velocity: 100)
        ])
    }

    func testRunningStatusNoteOffViaZeroVelocity() {
        // 흔한 실기기 패턴: Note On status로 running status를 유지하며
        // velocity 0으로 Note Off를 표현.
        let result = parseMIDIMessages([
            0x90, 60, 100,
                  60, 0
        ])
        XCTAssertEqual(result, [
            .noteOn(channel: 0, note: 60, velocity: 100),
            .noteOff(channel: 0, note: 60, velocity: 0)
        ])
    }

    // MARK: 데이터 바이트 수가 다른 메시지

    func testControlChange() {
        let result = parseMIDIMessages([0xB0, 64, 127]) // 서스테인 페달 on
        XCTAssertEqual(result, [.controlChange(channel: 0, controller: 64, value: 127)])
    }

    func testProgramChangeUsesSingleDataByte() {
        // Program Change는 데이터 1바이트. 뒤에 다른 메시지가 이어져도 경계를 맞춰야 한다.
        let result = parseMIDIMessages([0xC0, 5, 0x90, 60, 100])
        XCTAssertEqual(result, [
            .programChange(channel: 0, program: 5),
            .noteOn(channel: 0, note: 60, velocity: 100)
        ])
    }

    func testChannelAftertouchUsesSingleDataByte() {
        let result = parseMIDIMessages([0xD0, 90])
        XCTAssertEqual(result, [.channelAftertouch(channel: 0, pressure: 90)])
    }

    func testPitchBendCombines14Bits() {
        // data1=LSB, data2=MSB. 가운데(벤딩 없음) = 8192 = LSB 0, MSB 64.
        let result = parseMIDIMessages([0xE0, 0, 64])
        XCTAssertEqual(result, [.pitchBend(channel: 0, value: 8192)])
    }

    func testPitchBendMax() {
        let result = parseMIDIMessages([0xE0, 127, 127])
        XCTAssertEqual(result, [.pitchBend(channel: 0, value: 16383)])
    }

    func testPolyAftertouch() {
        let result = parseMIDIMessages([0xA0, 60, 80])
        XCTAssertEqual(result, [.polyAftertouch(channel: 0, note: 60, pressure: 80)])
    }

    // MARK: 경계/방어 케이스

    func testEmptyInput() {
        XCTAssertEqual(parseMIDIMessages([]), [])
    }

    func testIncompleteMessageAtEndIsDropped() {
        // 마지막 Note On의 데이터가 모자라면 그 메시지만 버리고 앞은 살린다.
        let result = parseMIDIMessages([0x90, 60, 100, 0x90, 64])
        XCTAssertEqual(result, [.noteOn(channel: 0, note: 60, velocity: 100)])
    }

    func testStrayDataByteWithoutStatusIsSkipped() {
        // 참조할 status 없이 데이터 바이트만 오면 건너뛰고, 이후 정상 메시지는 해석한다.
        let result = parseMIDIMessages([50, 60, 0x90, 62, 100])
        XCTAssertEqual(result, [.noteOn(channel: 0, note: 62, velocity: 100)])
    }

    func testSysExIsSkipped() {
        // 0xF0 ~ 0xF7 사이는 통째로 건너뛰고, 그 뒤 Note On은 해석한다.
        let result = parseMIDIMessages([0xF0, 0x7E, 0x01, 0x02, 0xF7, 0x90, 60, 100])
        XCTAssertEqual(result, [.noteOn(channel: 0, note: 60, velocity: 100)])
    }

    func testSystemRealTimeByteIsIgnored() {
        // 시스템 실시간(0xF8 타이밍 클럭)이 메시지 사이에 끼어도 무시하고 정상 파싱.
        let result = parseMIDIMessages([0x90, 60, 100, 0xF8, 0x90, 64, 100])
        XCTAssertEqual(result, [
            .noteOn(channel: 0, note: 60, velocity: 100),
            .noteOn(channel: 0, note: 64, velocity: 100)
        ])
    }

    func testSystemCommonCancelsRunningStatus() {
        // 시스템 커먼(0xF3 Song Select) 뒤에 데이터만 오면 running status가 취소돼 건너뛴다.
        let result = parseMIDIMessages([0x90, 60, 100, 0xF3, 5, 64, 100])
        XCTAssertEqual(result, [.noteOn(channel: 0, note: 60, velocity: 100)])
    }
}
