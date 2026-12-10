import XCTest
@testable import Telopper

@MainActor
final class RecordingPreferencesAndHapticsTests: XCTestCase {
    func testTemporaryChangesNeverBecomeSavedDefaults() {
        let name = "RecordingPreferencesTests.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let preferences = RecordingPreferences(defaults: defaults)
        XCTAssertFalse(preferences.current.hapticsEnabled)
        XCTAssertFalse(preferences.current.resultVibration)
        var once = preferences.current
        once.hapticsEnabled = true
        once.showRemainingTime = false
        preferences.apply(once, saveForFuture: false)
        XCTAssertTrue(preferences.current.resultVibration)
        XCTAssertFalse(RecordingPreferences(defaults: defaults).current.hapticsEnabled)
        preferences.beginSession()
        XCTAssertFalse(preferences.current.hapticsEnabled)
        XCTAssertTrue(preferences.current.showRemainingTime)
    }

    func testSavedChoicesSurviveRelaunchButLaterTemporaryChoicesDoNotOverwriteThem() {
        let name = "RecordingPreferencesTests.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let preferences = RecordingPreferences(defaults: defaults)
        var saved = RecordingSettings()
        saved.hapticsEnabled = true
        saved.challengeEnabled = true
        preferences.apply(saved, saveForFuture: true)
        XCTAssertEqual(RecordingPreferences(defaults: defaults).current, saved)
        var temporary = saved
        temporary.hapticsEnabled = false
        preferences.apply(temporary, saveForFuture: false)
        XCTAssertFalse(preferences.current.resultVibration)
        preferences.beginSession()
        XCTAssertEqual(preferences.current, saved)
    }

    func testOneTimeChoiceInSettingsAppliesToTheNextRecordingOnly() {
        let name = "RecordingPreferencesTests.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let preferences = RecordingPreferences(defaults: defaults)
        var once = RecordingSettings()
        once.hapticsEnabled = true
        preferences.apply(once, saveForFuture: false, reserveForNextSession: true)
        preferences.beginSession()
        XCTAssertTrue(preferences.current.hapticsEnabled)
        preferences.endSession()
        XCTAssertFalse(preferences.current.hapticsEnabled)
        preferences.beginSession()
        XCTAssertFalse(preferences.current.hapticsEnabled)
    }

    func testTelopSequenceCountsNewCardIdentitiesAcrossWordsAndResetsAfterGap() {
        var sequence = TelopHapticSequence()
        let first = UUID(), second = UUID(), third = UUID(), fourth = UUID()
        XCTAssertEqual(sequence.receive(ids: [first], at: 1, enabled: true), .word)
        XCTAssertNil(sequence.receive(ids: [first], at: 1.2, enabled: true))
        let combo = sequence.receive(ids: [first, second], at: 2, enabled: true)
        XCTAssertEqual(combo, .flow(2))
        XCTAssertGreaterThan(combo!.duration, TelopHapticCue.word.duration)
        XCTAssertNil(sequence.receive(ids: [third], at: 2.2, enabled: false))
        XCTAssertNil(sequence.receive(ids: [third], at: 2.3, enabled: true))
        XCTAssertEqual(sequence.receive(ids: [fourth], at: 10, enabled: true), .word)
    }

    func testBatchProducesOneBoundedCueAndPatternsAreValidWithoutHardware() throws {
        var sequence = TelopHapticSequence()
        XCTAssertEqual(sequence.receive(ids: [UUID(), UUID()], at: 0, enabled: true), .flow(2))
        XCTAssertLessThanOrEqual(TelopHapticCue.flow(100).duration, 0.48)
        for cue in [TelopHapticCue.word, .flow(2), .flow(6), .success] {
            XCTAssertNoThrow(try TelopHaptics.pattern(cue))
        }
    }
}
