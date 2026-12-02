import XCTest
@testable import Telopper

@MainActor
final class ScreenBrightnessTests: XCTestCase {
    func testSliderClampsAndRestoresTheOriginalBrightnessOnlyOnce() {
        var screen = 0.7
        var writes: [Double] = []
        let brightness = ScreenBrightnessController(read: { screen }, write: { screen = $0; writes.append($0) })
        brightness.begin()
        brightness.set(0.2)
        brightness.begin()
        brightness.set(2)
        XCTAssertEqual(screen, 1)
        brightness.set(-1)
        XCTAssertEqual(screen, 0)
        brightness.set(.nan)
        XCTAssertEqual(screen, 0)
        brightness.restore()
        XCTAssertEqual(screen, 0.7)
        let count = writes.count
        brightness.restore()
        brightness.set(0.1)
        XCTAssertEqual(writes.count, count)
    }

    func testNewRecordingCapturesTheCurrentBrightnessAgain() {
        var screen = 0.3
        let brightness = ScreenBrightnessController(read: { screen }, write: { screen = $0 })
        brightness.begin()
        brightness.set(0.9)
        brightness.restore()
        screen = 0.6
        brightness.begin()
        brightness.set(0.1)
        brightness.restore()
        XCTAssertEqual(screen, 0.6)
    }
}
