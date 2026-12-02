import XCTest
@testable import TelopperCore

final class TelopSchedulerTests: XCTestCase {
    func testExcludedKnownWordsDoNotTakeSlotsAndAliasesStaySuppressed() {
        var scheduler = TelopScheduler(excludedTerms: ["整う"])
        XCTAssertEqual(scheduler.process(text: "整った。サウナ。", at: 0).map(\.term), ["サウナ"])
        _ = scheduler.process(text: "", at: 50)
        XCTAssertTrue(scheduler.process(text: "ととのった。サウナ。", at: 51).isEmpty)
        var nextRecording = TelopScheduler()
        XCTAssertEqual(nextRecording.process(text: "整った。サウナ。", at: 0).count, 2)
    }
    private var catalog: GlossaryCatalog {
        GlossaryCatalog(terms: [
            .init(term: "第一", explanation: "ひとつ目の言葉。"),
            .init(term: "第二", explanation: "ふたつ目の言葉。"),
            .init(term: "第三", explanation: "みっつ目の言葉。")
        ])
    }

    func testNeverShowsMoreThanTwoCardsAndExpiresAtBoundary() {
        var scheduler = TelopScheduler(catalog: catalog)
        XCTAssertEqual(scheduler.process(text: "第一と第二と第三", at: 0).count, 2)
        XCTAssertEqual(scheduler.activeEvents(at: 7.99).count, 2)
        XCTAssertTrue(scheduler.process(text: "第三", at: 1).isEmpty)
        XCTAssertTrue(scheduler.activeEvents(at: 8).isEmpty)
        _ = scheduler.process(text: "", at: 8)
        XCTAssertEqual(scheduler.process(text: "第三", at: 9).map(\.term), ["第三"])
        XCTAssertEqual(scheduler.events.count, 3)
    }

    func testPartialHypothesesDoNotDuplicateDuringTheRecording() {
        var scheduler = TelopScheduler()
        XCTAssertEqual(scheduler.process(text: "整った", at: 1).count, 1)
        XCTAssertTrue(scheduler.process(text: "整ったね", at: 2).isEmpty)
        XCTAssertTrue(scheduler.process(text: "整ったね、今日は", at: 60).isEmpty)
        XCTAssertEqual(scheduler.events.count, 1)
    }

    func testOncePerRecordingAndNewRecordingCanShowTheSameWord() {
        var scheduler = TelopScheduler(catalog: catalog)
        XCTAssertEqual(scheduler.process(text: "第一", at: 0).count, 1)
        _ = scheduler.process(text: "", at: 9)
        XCTAssertTrue(scheduler.process(text: "第一", at: 10).isEmpty)
        _ = scheduler.process(text: "別の話", at: 44)
        XCTAssertTrue(scheduler.process(text: "第一", at: 45).isEmpty)
        var nextRecording = TelopScheduler(catalog: catalog)
        XCTAssertEqual(nextRecording.process(text: "第一", at: 0).count, 1)
    }

    func testRevisedHypothesisCanIntroduceANewWord() {
        var scheduler = TelopScheduler(catalog: catalog)
        XCTAssertEqual(scheduler.process(text: "第一の話", at: 1).map(\.term), ["第一"])
        XCTAssertEqual(scheduler.process(text: "第一と第二の話", at: 2).map(\.term), ["第二"])
        XCTAssertTrue(scheduler.process(text: "第一と第二の話です", at: 3).isEmpty)
    }

    func testSessionCapPreventsFurtherEventsAfterCardsExpire() {
        var scheduler = TelopScheduler(catalog: catalog, maxEvents: 2)
        XCTAssertEqual(scheduler.process(text: "第一と第二", at: 0).count, 2)
        XCTAssertTrue(scheduler.process(text: "第三", at: 10).isEmpty)
        XCTAssertEqual(scheduler.events.count, 2)
    }

    func testInvalidOrOutOfOrderTimesDoNotMutateHistory() {
        var scheduler = TelopScheduler(catalog: catalog)
        XCTAssertTrue(scheduler.process(text: "第一", at: -.infinity).isEmpty)
        XCTAssertTrue(scheduler.process(text: "第一", at: -.leastNonzeroMagnitude).isEmpty)
        XCTAssertTrue(scheduler.process(text: "第一", at: .nan).isEmpty)
        XCTAssertEqual(scheduler.process(text: "第一", at: 5).count, 1)
        XCTAssertTrue(scheduler.process(text: "第二", at: 4).isEmpty)
        XCTAssertEqual(scheduler.events.map(\.term), ["第一"])
        XCTAssertTrue(scheduler.activeEvents(at: 4).isEmpty)
    }

    func testGeneratedReplacementPreservesCardIdentityAndRejectsOversizedText() throws {
        var scheduler = TelopScheduler(catalog: catalog)
        let event = try XCTUnwrap(scheduler.process(text: "第一", at: 0).first)
        scheduler.replaceExplanation(eventID: event.id, text: String(repeating: "あ", count: 31), origin: .onDeviceAI)
        XCTAssertEqual(scheduler.events.first?.origin, .dictionary)
        scheduler.replaceExplanation(eventID: event.id, text: "新しい説明です。", origin: .onDeviceAI)
        XCTAssertEqual(scheduler.events.first?.id, event.id)
        XCTAssertEqual(scheduler.events.first?.origin, .onDeviceAI)
        XCTAssertEqual(scheduler.events.first?.startTime, event.startTime)
        XCTAssertEqual(scheduler.events.count, 1)
    }

    func testHiddenCardFreesSlotImmediatelyAndDoesNotReturnAfterCooldown() throws {
        var scheduler = TelopScheduler(catalog: catalog)
        let first = try XCTUnwrap(scheduler.process(text: "第一と第二", at: 0).first)
        scheduler.hideTerm(eventID: first.id)
        XCTAssertEqual(scheduler.activeEvents(at: 1).map(\.term), ["第二"])
        XCTAssertEqual(scheduler.process(text: "第一と第二と第三", at: 1).map(\.term), ["第三"])
        XCTAssertEqual(scheduler.events.map(\.term), ["第二", "第三"])
        _ = scheduler.process(text: "", at: 60)
        XCTAssertTrue(scheduler.process(text: "第一", at: 61).isEmpty)
    }

    func testHiddenTermIsOmittedFromHistoryAndRemainsSuppressed() throws {
        var scheduler = TelopScheduler(catalog: catalog)
        let latest = try XCTUnwrap(scheduler.process(text: "第一", at: 0).first)
        scheduler.hideTerm(eventID: latest.id)
        _ = scheduler.process(text: "", at: 45)
        XCTAssertTrue(scheduler.process(text: "第一", at: 46).isEmpty)
        XCTAssertTrue(scheduler.events.isEmpty)
    }

    func testHidingDoesNotResetEmissionLimitAndUnknownIDDoesNothing() throws {
        var scheduler = TelopScheduler(catalog: catalog, maxEvents: 2)
        let first = try XCTUnwrap(scheduler.process(text: "第一と第二", at: 0).first)
        scheduler.hideTerm(eventID: UUID())
        XCTAssertEqual(scheduler.events.count, 2)
        scheduler.hideTerm(eventID: first.id)
        XCTAssertTrue(scheduler.process(text: "第三", at: 1).isEmpty)
        XCTAssertTrue(scheduler.process(text: "第三", at: 60).isEmpty)
        XCTAssertEqual(scheduler.events.count, 1)
    }
}
