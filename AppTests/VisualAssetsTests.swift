import TelopperCore
import UIKit
import XCTest
@testable import Telopper

@MainActor
final class VisualAssetsTests: XCTestCase {
    func testIllustrationsAreAvailableFromTheAppBundle() {
        let stamps = VocabularyStamp.allCases.map(\.illustrationName)
        XCTAssertEqual(Set(stamps).count, 8)
        let traits = ConversationAxis.allCases.map(\.illustrationName)
        XCTAssertEqual(Set(traits).count, 8)
        let illustrations = stamps + traits + [
            "word_book", "conversation_book", "challenge_clear",
            "conversation_reveal", "empty_words", "empty_conversations",
            "word_period", "word_setting"
        ]
        for name in illustrations {
            XCTAssertNotNil(UIImage(named: name), "Missing illustration \(name)")
        }
    }
}
