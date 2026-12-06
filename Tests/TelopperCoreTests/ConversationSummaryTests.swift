import Foundation
import XCTest
@testable import TelopperCore

final class ConversationSummaryTests: XCTestCase {
    private func session(_ text: String) -> RecordingSession {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        return .init(startedAt: date, endedAt: date.addingTimeInterval(30), style: .variety,
                     segments: [.init(text: text, startTime: 0, endTime: 30)], telops: [])
    }

    func testRepeatedSingleWordOrUnknownWordsDoNotForceASummary() {
        XCTAssertNil(ConversationSummary.make(for: session("サウナ、サウナ、サウナ。")))
        XCTAssertNil(ConversationSummary.make(for: session("こんにちは。いい天気。")))
    }

    func testLeadingTagsSelectTheSameSceneFamilyAcrossGenres() {
        let science = ConversationSummary.make(for: session("発酵とうま味、カフェインの話。"))
        let researchTitles = ConversationScenes.scenesByAxis[[.expertise, .analysis], default: []]
        XCTAssertTrue(researchTitles.contains(science?.title ?? ""))
        XCTAssertEqual(Set(science?.words ?? []), ["発酵", "うま味", "カフェイン"])
        XCTAssertEqual(science?.fraction(for: .expertise), 1)
        XCTAssertEqual(science?.fraction(for: .relaxation), 1.0 / 3)
        XCTAssertEqual(science?.fraction(for: .humor), 0)

        let catalog = GlossaryCatalog(terms: [
            .init(term: "科学", conversationTags: [.expertise, .analysis], explanation: "", metadata: .init(category: .nature)),
            .init(term: "会議", conversationTags: [.expertise, .analysis], explanation: "", metadata: .init(category: .everyday))
        ])
        let other = ConversationSummary.make(for: session("科学と会議。"), catalog: catalog)
        XCTAssertTrue(researchTitles.contains(other?.title ?? ""))
    }

    func testTagsAndRepeatedAliasesDoNotInflateAxisShares() {
        let summary = ConversationSummary.make(for: session("整った。サウナ。ととのった。サウナ。"))
        XCTAssertEqual(summary?.words.count, 2)
        XCTAssertEqual(summary?.tagCounts[.relaxation], 2)
        XCTAssertEqual(summary?.fraction(for: .curiosity), 0.5)
        XCTAssertEqual(summary?.title, ConversationSummary.make(for: session("サウナで整う。"))?.title)
    }

    func testRecordingDurationDoesNotAffectTheSummary() throws {
        var recording = session("ファミコンと写ルンです、カフェインの話。")
        let short = try XCTUnwrap(ConversationSummary.make(for: recording))
        XCTAssertEqual(short.title, "1980年代の放課後")

        recording.endedAt = recording.startedAt.addingTimeInterval(300)
        XCTAssertEqual(ConversationSummary.make(for: recording), short)

        recording.endedAt = recording.startedAt.addingTimeInterval(900)
        XCTAssertEqual(ConversationSummary.make(for: recording), short)
    }

    func testPeriodAxisUsesTheShareOfDistinctTaggedWordsWithPeriodClues() throws {
        let none = try XCTUnwrap(ConversationSummary.make(for: session("発酵とうま味。")))
        let mixed = try XCTUnwrap(ConversationSummary.make(for: session("ファミコン、ファミリーコンピュータ。発酵とうま味。")))
        let all = try XCTUnwrap(ConversationSummary.make(for: session("ファミコン、黒電話。")))
        XCTAssertEqual(none.periodClueFraction, 0)
        XCTAssertEqual(mixed.periodClueFraction, 1.0 / 3)
        XCTAssertFalse(mixed.title.hasPrefix("1980年代"))
        XCTAssertFalse(mixed.title.hasPrefix("昭和"))
        XCTAssertEqual(all.periodClueFraction, 1)
    }

    func testSchoolSettingNeedsIndependentWordsRatherThanAMatchingSubstring() {
        let catalog = GlossaryCatalog()
        XCTAssertEqual(catalog.candidates(in: "黒板消しと黒板けし").map(\.id), ["黒板消し"])
        let board = catalog.candidates(in: "黒板を拭いた").first { $0.id == "黒板" }
        XCTAssertEqual(board.map { catalog.occurrenceCount(of: $0, in: "黒板と黒板消し") }, 1)

        let school = ConversationSummary.make(for: session("黒板と黒板消しを使った。"))
        XCTAssertEqual(school?.title, "学校での理科の質問タイム")
        XCTAssertEqual(school?.fraction(for: .expertise), 1)
        let single = ConversationSummary.make(for: session("黒板消し、黒板消し。コスパの話。"))
        XCTAssertFalse(single?.title.hasPrefix("学校での") ?? true)
    }

    func testSettingDoesNotOverrideMoreVariedOrTiedConversationsAndKeepsSavedTitle() {
        let mixed = ConversationSummary.make(for: session("黒板、時間割、味見、隠し味。"))
        XCTAssertFalse(mixed?.title.hasPrefix("学校での") ?? true)
        XCTAssertFalse(mixed?.title.hasPrefix("台所での") ?? true)

        let incidental = ConversationSummary.make(for: session("黒板と時間割、待ち合わせ、夜更かし、コスパ、相棒、気まずい。"))
        XCTAssertFalse(incidental?.title.hasPrefix("学校での") ?? true)

        var saved = session("黒板と時間割。")
        saved.conversationScene = "保存済みの作戦会議"
        XCTAssertEqual(ConversationSummary.make(for: saved)?.title, "保存済みの作戦会議")
    }

    func testPeriodNeedsMultipleDistinctCluesAndPrefersTheMoreSpecificDecade() {
        XCTAssertEqual(ConversationSummary.make(for: session("ファミコンと写ルンです。"))?.title, "1980年代の放課後")
        XCTAssertEqual(ConversationSummary.make(for: session("黒電話とウォークマン。"))?.title, "昭和の茶の間")
        XCTAssertEqual(ConversationSummary.make(for: session("黒電話とファミコン。"))?.title, "昭和の茶の間")
        let mixed = ConversationSummary.make(for: session("ファミコン、ファミリーコンピュータ。待ち合わせで寄り道。"))
        XCTAssertNotNil(mixed)
        XCTAssertFalse(mixed?.title.hasPrefix("昭和") ?? true)
        XCTAssertFalse(mixed?.title.hasPrefix("1980年代") ?? true)
        XCTAssertFalse(GlossaryCatalog().candidates(in: "スーパーファミコンで遊んだ").contains { $0.id == "ファミコン" })
    }

    func testPeriodCanQualifyTheSettingAndCannotOverwriteASavedTitle() {
        var recording = session("黒電話にウォークマン。黒板と黒板消し、時間割。")
        XCTAssertTrue(ConversationSummary.make(for: recording)?.title.hasPrefix("昭和の学校での") ?? false)
        recording.conversationScene = "保存済みの総括"
        XCTAssertEqual(ConversationSummary.make(for: recording)?.title, "保存済みの総括")
    }

    func testEachBuiltInWordHasNonemptyDistinctConversationTags() {
        XCTAssertEqual(ConversationAxis.allCases.count, 8)
        for word in GlossaryCatalog.defaultTerms {
            let tags = word.conversationTags ?? []
            XCTAssertFalse(tags.isEmpty, word.term)
            XCTAssertEqual(Set(tags).count, tags.count, word.term)
        }
    }

    func testEachAxisPairHasFourDistinctScenesAndSingleAxesAlsoHaveVariety() {
        let axes = ConversationAxis.allCases
        let scenes = ConversationScenes.scenesByAxis
        for (index, first) in axes.enumerated() {
            XCTAssertEqual(scenes[[first]]?.count, 2)
            for second in axes.dropFirst(index + 1) {
                XCTAssertEqual(scenes[[first, second]]?.count, 4)
            }
        }
        let allScenes = scenes.values.flatMap { $0 }
        XCTAssertEqual(allScenes.count, 128)
        XCTAssertEqual(Set(allScenes).count, allScenes.count)
        XCTAssertTrue(allScenes.allSatisfy { (1...12).contains($0.count) })
    }

    func testSceneSelectionVariesWithinTheSamePairButStaysStableWhenWordsAreReordered() {
        let axes: Set<ConversationAxis> = [.expertise, .analysis]
        let words = ["発酵", "カフェイン", "うま味", "解像度", "ドーパミン", "テンポ", "機械学習"]
        let variants = words.compactMap { ConversationScenes.title(for: axes, words: ["発酵", $0]) }
        XCTAssertGreaterThan(Set(variants).count, 1)
        XCTAssertEqual(ConversationScenes.title(for: axes, words: words),
                       ConversationScenes.title(for: axes, words: Array(words.reversed())))
    }

    func testStaleTelopsNeverAddEvidenceAndOutputIsDeterministic() {
        var saved = session("普通の話。")
        saved.telops = ["サウナ", "整う"].map { .init(term: $0, explanation: "説明。", startTime: 0) }
        XCTAssertNil(ConversationSummary.make(for: saved))
        let rich = session("ガチで大喜利のオチを考える。APIと生成AI。")
        XCTAssertEqual(ConversationSummary.make(for: rich), ConversationSummary.make(for: rich))
    }
    func testSaunaConversationHasGroundedTitleAndTwoDecisiveWords() throws {
        let summary = try XCTUnwrap(ConversationSummary.make(for: session("サウナで整う。推しとコスパの話。")))
        XCTAssertEqual(summary.title, "湯上がりの休憩室")
        XCTAssertEqual(Set(summary.decisiveWords), ["サウナ", "整う"])
        let period = try XCTUnwrap(ConversationSummary.make(for: session("ファミコンと写ルンです。")))
        XCTAssertEqual(Set(period.decisiveWords), ["ファミコン", "写ルンです"])
        XCTAssertEqual(period.title, "1980年代の放課後")
        var saved = session("黒板と黒板消し。ファミコンと写ルンです。")
        saved.conversationScene = "1980年代の学校での理科の質問タイム"
        XCTAssertEqual(Set(try XCTUnwrap(ConversationSummary.make(for: saved)).decisiveWords), ["ファミコン", "写ルンです"])
    }

}
