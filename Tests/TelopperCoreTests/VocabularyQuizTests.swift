import XCTest
@testable import TelopperCore

final class VocabularyQuizTests: XCTestCase {
    func testQuizHasFiveDistinctWordsWithOneCorrectChoiceEach() {
        let quiz = VocabularyQuiz()
        XCTAssertEqual(quiz.questions.count, 5)
        XCTAssertEqual(Set(quiz.questions.map(\.term.id)).count, 5)
        for question in quiz.questions {
            XCTAssertEqual(Set(question.choices).count, 3)
            XCTAssertEqual(question.choices.filter { $0 == question.term.explanation }.count, 1)
        }
    }

    func testQuizScoresEachQuestionOnceAndStopsAfterTheLastAnswer() throws {
        var quiz = VocabularyQuiz()
        quiz.advance()
        XCTAssertEqual(quiz.currentIndex, 0)

        for index in quiz.questions.indices {
            let question = try XCTUnwrap(quiz.currentQuestion)
            let correct = question.term.explanation
            let wrong = try XCTUnwrap(question.choices.first { $0 != correct })
            let choice = index.isMultiple(of: 2) ? correct : wrong
            quiz.select("")
            XCTAssertNil(quiz.selectedAnswer)
            quiz.select(choice)
            quiz.select(choice == correct ? wrong : correct)
            XCTAssertEqual(quiz.selectedAnswer, choice)
            quiz.advance()
        }

        XCTAssertNil(quiz.currentQuestion)
        XCTAssertEqual(quiz.answers.count, 5)
        XCTAssertEqual(quiz.correctCount, 3)
        quiz.advance()
        quiz.select("採点済み")
        XCTAssertEqual(quiz.currentIndex, quiz.questions.count)
        XCTAssertEqual(quiz.answers.count, 5)
    }
}
