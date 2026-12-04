import Foundation
import XCTest
@testable import TelopperCore

final class ReviewedDailyVocabularyTests: XCTestCase {
    private let catalog = GlossaryCatalog()

    func testAcceptedBatchHasSourcesReadingsAndNoCanonicalOrAliasCollisions() {
        let words = GlossaryCatalog.reviewedDailyVocabulary
        XCTAssertEqual(words.count, 128)
        XCTAssertEqual(catalog.terms.count, 369)
        XCTAssertTrue(words.allSatisfy { !($0.metadata?.reading.isEmpty ?? true) })
        XCTAssertTrue(words.allSatisfy { !($0.metadata?.sources.isEmpty ?? true) })
        var owner: [String: String] = [:]
        for term in catalog.terms {
            for spelling in [term.term] + term.aliases {
                let key = spelling.precomposedStringWithCompatibilityMapping.lowercased()
                if let original = owner[key] { XCTAssertEqual(original, term.id, spelling) }
                owner[key] = term.id
            }
        }
        XCTAssertFalse(catalog.terms.contains { $0.term == "だし" })
    }

    func testLongerWeatherAndCalendarWordsDoNotEmitTheirShorterComponents() {
        for (caption, expected, excluded) in [
            ("今日は真夏日だ。", "真夏日", "夏日"),
            ("明日は真冬日だ。", "真冬日", "冬日"),
            ("梅雨入りした。", "梅雨入り", "梅雨"),
            ("梅雨明けだ。", "梅雨明け", "梅雨"),
            ("今年は空梅雨。", "空梅雨", "梅雨"),
            ("菜種梅雨が続く。", "菜種梅雨", "梅雨"),
            ("梅雨の中休みだ。", "梅雨の中休み", "梅雨"),
            ("秋の長雨だね。", "秋の長雨", "長雨"),
            ("木枯らし１号が吹いた。", "木枯らし1号", "木枯らし"),
            ("土用の丑の日だ。", "土用の丑の日", "土用"),
            ("残暑見舞いを書こう。", "残暑見舞い", "残暑")
        ] {
            let ids = Set(catalog.candidates(in: caption).map(\.id))
            XCTAssertTrue(ids.contains(expected), caption)
            XCTAssertFalse(ids.contains(excluded), caption)
        }
        XCTAssertEqual(catalog.occurrenceCount(of: catalog.terms.first { $0.id == "夏日" }!,
                                               in: "真夏日の翌日は夏日だった。"), 1)
    }

    func testNonweatherAndNonfoodCompoundsDoNotTriggerRelatedDefinitions() {
        for (caption, excluded) in [
            ("平和食堂で和食器を買った。", "和食"),
            ("花見川区できれいな花見たいな。", "花見"),
            ("新会社の設立春ごろになりそう。", "立春"),
            ("紙吹雪と桜吹雪。", "吹雪"),
            ("カマキリの共食い。", "共食"),
            ("彼岸花が咲いた。", "彼岸"),
            ("みぞれ煮とみぞれ鍋。", "みぞれ"),
            ("スーパー銭湯に行った。", "銭湯"),
            ("折り紙付きの品物だ。", "折り紙"),
            ("観客が雪崩れ込んだ。", "雪崩")
        ] {
            XCTAssertFalse(catalog.candidates(in: caption).contains { $0.id == excluded }, caption)
        }
        XCTAssertTrue(catalog.candidates(in: "花見に行って、和食を食べ、銭湯へ寄った。").contains { $0.id == "花見" })
        XCTAssertFalse(catalog.candidates(in: "好きだし、ただし予定は未定。").contains { $0.id == "だし" })
    }

    func testDashiUsesLongCookingSpellingsWithoutMatchingTheConjunction() {
        let word = catalog.terms.first { $0.id == "だし汁" }!
        for caption in ["だし汁を取った。", "だしじるを使う。", "出し汁を加える。", "出汁が効いている。"] {
            XCTAssertTrue(catalog.candidates(in: caption).contains { $0.id == word.id }, caption)
        }
        for caption in ["好きだし、私だし。", "ただし、明日は休み。", "だしぬけの話だった。"] {
            XCTAssertFalse(catalog.candidates(in: caption).contains { $0.id == word.id }, caption)
        }
        XCTAssertEqual(catalog.occurrenceCount(of: word, in: "だし汁と出汁とだしじる。"), 3)
    }

    func testAliasesMergeOccurrencesAndMoonNamesRemainDistinct() {
        let dish = catalog.terms.first { $0.id == "おせち" }!
        XCTAssertEqual(catalog.occurrenceCount(of: dish, in: "おせち料理を作る。おせちも買う。"), 2)
        XCTAssertFalse(catalog.terms.contains { $0.id == "おせち料理" })
        XCTAssertEqual(catalog.candidates(in: "十五夜").map(\.id), ["十五夜"])
        XCTAssertEqual(catalog.candidates(in: "中秋の名月").map(\.id), ["中秋の名月"])
        XCTAssertTrue(catalog.candidates(in: "ｗｂｇｔが高い").contains { $0.id == "暑さ指数" })
        XCTAssertFalse(catalog.candidates(in: "my_WBGT_tool").contains { $0.id == "暑さ指数" })
    }

    func testPrefixRulesSurviveJSONAndOldTermsStillDecode() throws {
        let word = catalog.terms.first { $0.id == "夏日" }!
        let decoded = try JSONDecoder().decode(GlossaryTerm.self, from: JSONEncoder().encode(word))
        XCTAssertEqual(word, decoded)
        let rebuilt = GlossaryCatalog(terms: [decoded])
        XCTAssertTrue(rebuilt.candidates(in: "真夏日").isEmpty)
        XCTAssertEqual(rebuilt.candidates(in: "夏日").map(\.id), ["夏日"])
        let legacy = Data(#"{"term":"夏日","explanation":"昔の履歴","aliases":[]}"#.utf8)
        let old = try JSONDecoder().decode(GlossaryTerm.self, from: legacy)
        XCTAssertTrue(old.blockedPrefixes.isEmpty)
    }

    func testNewWordsReachEncyclopediaAndResultsWithoutCountingShorterComponents() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let session = RecordingSession(startedAt: start, endedAt: start.addingTimeInterval(30), style: .variety,
            segments: [.init(text: "真夏日におせち料理とおせちの話。", startTime: 0, endTime: 30)], telops: [])
        let results = RecordingResults(session: session, knownTerms: [])
        XCTAssertEqual(Set(results.newWords.map(\.id)), ["真夏日", "おせち"])
        XCTAssertEqual(results.afterCount, 2)
        let encyclopedia = WordEncyclopedia(sessions: [session])
        XCTAssertEqual(encyclopedia.totalCount, 369)
        XCTAssertEqual(encyclopedia.usedCount, 2)
    }
}
