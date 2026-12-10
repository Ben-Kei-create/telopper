import XCTest
@testable import TelopperCore

final class ChallengeExplanationTests: XCTestCase {
    private let short = GlossaryTerm(term: "テロップ", explanation: "画面に重なる文字。")
    private let compound = GlossaryTerm(term: "歌詞テロップ", explanation: "歌詞を映すテロップ。")

    func testSolvedCompoundEmitsOnlyItsOwnDefinitionRegardlessOfCatalogOrder() {
        for terms in [[short, compound], [compound, short]] {
            var scheduler = TelopScheduler(catalog: .init(terms: terms))
            XCTAssertEqual(scheduler.processRecognizedTerm(id: compound.id, at: 0).map(\.term), [compound.id])
            XCTAssertEqual(scheduler.events.count, 1)
            XCTAssertTrue(scheduler.processRecognizedTerm(id: compound.id, at: 10).isEmpty)
            scheduler.clearDisplay()
            XCTAssertEqual(scheduler.processRecognizedTerm(id: short.id, at: 11).map(\.term), [short.id])
        }
    }

    func testExactAdmissionKeepsExclusionsHidingTimeAndSessionLimits() {
        let catalog = GlossaryCatalog(terms: [short, compound])
        var excluded = TelopScheduler(catalog: catalog, excludedTerms: [compound.id])
        XCTAssertTrue(excluded.processRecognizedTerm(id: compound.id, at: 0).isEmpty)
        var limited = TelopScheduler(catalog: catalog, maxEvents: 1)
        let event = limited.processRecognizedTerm(id: compound.id, at: 0).first!
        limited.hideTerm(eventID: event.id)
        XCTAssertTrue(limited.processRecognizedTerm(id: short.id, at: 10).isEmpty)
        var valid = TelopScheduler(catalog: catalog)
        XCTAssertTrue(valid.processRecognizedTerm(id: "未登録語", at: 0).isEmpty)
        XCTAssertTrue(valid.processRecognizedTerm(id: short.id, at: -.infinity).isEmpty)
        XCTAssertEqual(valid.processRecognizedTerm(id: short.id, at: 4).count, 1)
        XCTAssertTrue(valid.processRecognizedTerm(id: compound.id, at: 3).isEmpty)
    }
}
