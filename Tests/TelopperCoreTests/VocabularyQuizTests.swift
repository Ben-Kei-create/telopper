import XCTest
@testable import TelopperCore

final class VocabularyQuizTests: XCTestCase {
    func testQuizHasTwentyDistinctWordsWithOneCorrectChoiceEach() {
        let quiz = VocabularyQuiz()
        XCTAssertEqual(quiz.questions.count, 20)
        XCTAssertEqual(Set(quiz.questions.map(\.term.id)).count, 20)
        for question in quiz.questions {
            XCTAssertEqual(Set(question.choices).count, 3)
            XCTAssertEqual(question.choices.filter { $0 == question.term.explanation }.count, 1)
        }
    }

    func testQuizScoresEachQuestionOnceAndStopsAfterTheLastAnswer() throws {
        var quiz = VocabularyQuiz()
        quiz.advance()
        XCTAssertEqual(quiz.currentIndex, 0)
        XCTAssertNil(quiz.result)

        for index in quiz.questions.indices {
            let question = try XCTUnwrap(quiz.currentQuestion)
            let correct = question.term.explanation
            let wrong = try XCTUnwrap(question.choices.first { $0 != correct })
            let choice = index % 3 == 2 ? wrong : correct
            quiz.select("", elapsed: 99)
            XCTAssertNil(quiz.selectedAnswer)
            quiz.select(choice, elapsed: 2)
            quiz.select(choice == correct ? wrong : correct, elapsed: 99)
            XCTAssertEqual(quiz.selectedAnswer, choice)
            if index == quiz.questions.count - 1 {
                XCTAssertNotNil(quiz.result, "The last answer earns a title even before opening the results.")
            } else {
                XCTAssertNil(quiz.result)
            }
            quiz.advance()
        }

        XCTAssertNil(quiz.currentQuestion)
        let result = try XCTUnwrap(quiz.result)
        XCTAssertEqual(result.correctCount, 14)
        XCTAssertEqual(result.accuracyPercent, 70)
        XCTAssertEqual(result.longestStreak, 2)
        XCTAssertEqual(result.answerTime, 40)
        quiz.advance()
        quiz.select("採点済み", elapsed: 99)
        XCTAssertEqual(quiz.currentIndex, quiz.questions.count)
        XCTAssertEqual(quiz.answers.count, 20)
    }

    func testTitleChangesWithAccuracyTimeAndLongestStreak() throws {
        let fast = try finish(wrongIndices: [16, 17, 18, 19], secondsPerAnswer: 4)
        let slow = try finish(wrongIndices: [16, 17, 18, 19], secondsPerAnswer: 12)
        let interrupted = try finish(wrongIndices: [4, 9, 14, 19], secondsPerAnswer: 4)
        let quickGuesses = try finish(wrongIndices: Set(0..<20), secondsPerAnswer: 1)

        XCTAssertEqual(fast.accuracyPercent, slow.accuracyPercent)
        XCTAssertEqual(fast.longestStreak, slow.longestStreak)
        XCTAssertEqual(fast.title, "ことばの見極めが鮮やかな人")
        XCTAssertEqual(slow.title, "ことば選びが堅実な人")
        XCTAssertEqual(fast.accuracyPercent, interrupted.accuracyPercent)
        XCTAssertEqual(fast.answerTime, interrupted.answerTime)
        XCTAssertEqual(interrupted.title, "ことばの読み解きが得意な人")
        XCTAssertEqual(quickGuesses.title, "ことばに好奇心旺盛な人")
    }

    private func finish(wrongIndices: Set<Int>, secondsPerAnswer: TimeInterval) throws -> VocabularyQuiz.Result {
        var quiz = VocabularyQuiz()
        for index in quiz.questions.indices {
            let question = try XCTUnwrap(quiz.currentQuestion)
            let correct = question.term.explanation
            let answer = wrongIndices.contains(index) ? try XCTUnwrap(question.choices.first { $0 != correct }) : correct
            quiz.select(answer, elapsed: secondsPerAnswer)
            quiz.advance()
        }
        return try XCTUnwrap(quiz.result)
    }
}
