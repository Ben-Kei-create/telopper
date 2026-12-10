import XCTest
@testable import Telopper

@MainActor
final class HomeWaterMotionTests: XCTestCase {
    func testSwipeRisesGraduallyThenSettlesWithoutAnInstantJump() {
        var impulse = HomeFloatImpulse()
        impulse.lift(at: 10, distance: 140)
        XCTAssertEqual(impulse.displacement(at: 10), 0)
        let early = impulse.displacement(at: 10.5)
        let peak = impulse.displacement(at: 12.8)
        XCTAssertLessThan(early, 0)
        XCTAssertLessThan(peak, early)
        XCTAssertGreaterThanOrEqual(peak, -11)
        XCTAssertGreaterThan(impulse.displacement(at: 20), peak)
        XCTAssertEqual(impulse.displacement(at: 100), 0)
    }

    func testTapDoesNotLiftAndRepeatedSwipeCannotAccumulateUnboundedForce() {
        var impulse = HomeFloatImpulse()
        impulse.lift(at: 0, distance: 5)
        XCTAssertEqual(impulse.displacement(at: 3), 0)
        for index in 0..<100 { impulse.lift(at: Double(index), distance: 10_000) }
        XCTAssertGreaterThanOrEqual(impulse.displacement(at: 101.8), -11)
        let before = impulse.displacement(at: 102)
        impulse.lift(at: 102, distance: 80)
        XCTAssertEqual(impulse.displacement(at: 102), before, accuracy: 0.000001)
        impulse.lift(at: .nan, distance: .infinity)
        XCTAssertTrue(impulse.displacement(at: 102).isFinite)
    }

    func testStoppingClearsMotionAndPreventsFurtherTicks() async throws {
        let motion = HomeWaterMotion()
        motion.setActive(true)
        defer { motion.setActive(false) }
        XCTAssertTrue(motion.isRunning)
        // The simulator may still be completing its initial UI layout; wait for a tick,
        // rather than assuming the main run loop has serviced its timer after 250 ms.
        for _ in 0..<60 where motion.elapsed == 0 {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertGreaterThan(motion.elapsed, 0)
        motion.setActive(false)
        XCTAssertFalse(motion.isRunning)
        XCTAssertEqual(motion.tilt, .zero)
        XCTAssertEqual(motion.elapsed, 0)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(motion.elapsed, 0)
        XCTAssertEqual(motion.tilt, .zero)
    }

    func testRepeatedActivationDoesNotRestartTheClock() async throws {
        let motion = HomeWaterMotion()
        motion.setActive(true)
        defer { motion.setActive(false) }
        // The simulator may still be completing its initial UI layout; wait for a tick,
        // rather than assuming the main run loop has serviced its timer after 250 ms.
        for _ in 0..<60 where motion.elapsed == 0 {
            try await Task.sleep(for: .milliseconds(50))
        }
        let elapsed = motion.elapsed
        XCTAssertGreaterThan(elapsed, 0)
        motion.setActive(true)
        XCTAssertEqual(motion.elapsed, elapsed)
        motion.setActive(false)
        motion.setActive(false)
        XCTAssertFalse(motion.isRunning)
        motion.setActive(true)
        XCTAssertTrue(motion.isRunning)
        XCTAssertEqual(motion.elapsed, 0)
        XCTAssertEqual(motion.tilt, .zero)
    }
}
