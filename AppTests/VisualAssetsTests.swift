import TelopperCore
import UIKit
import XCTest
@testable import Telopper

@MainActor
final class VisualAssetsTests: XCTestCase {
    func testIllustrationsAreAvailableFromTheAppBundle() {
        let stamps = VocabularyStamp.allCases.map(\.illustrationName)
        XCTAssertEqual(Set(stamps).count, 8)
        let illustrations = stamps + [
            "word_book", "conversation_book", "challenge_clear",
            "conversation_reveal", "empty_words", "empty_conversations"
        ]
        for name in illustrations {
            XCTAssertNotNil(UIImage(named: name), "Missing illustration \(name)")
        }
    }
}
