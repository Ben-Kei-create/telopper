import SwiftUI
import TelopperCore

struct VocabularyQuizView: View {
    let onComplete: (String) -> Void
    @Environment(\.scenePhase) private var scenePhase
    @State private var quiz = VocabularyQuiz()
    @State private var questionStartedAt: TimeInterval?
    @State private var activeAnswerTime: TimeInterval = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let question = quiz.currentQuestion {
                    questionContent(question)
                } else if let result = quiz.result {
                    results(result)
                }
            }
            .padding(22)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .id(quiz.currentIndex)
        .navigationTitle("語彙力診断テスト")
        .navigationBarTitleDisplayMode(.inline)
        .foregroundStyle(TVTheme.ink)
        .background(PopBackdrop())
        .onAppear { updateAnswerClock(running: scenePhase == .active) }
        .onChange(of: scenePhase) { _, phase in updateAnswerClock(running: phase == .active) }
        .onDisappear { updateAnswerClock(running: false) }
    }

    @ViewBuilder
    private func questionContent(_ question: VocabularyQuiz.Question) -> some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(quiz.currentIndex + 1) / \(quiz.questions.count) 問")
                    .font(TVTheme.number(14, relativeTo: .subheadline).weight(.bold))
                ProgressView(value: Double(quiz.currentIndex + 1), total: Double(quiz.questions.count))
                    .tint(TVTheme.pink)
                    .accessibilityHidden(true)
                Text("このことばの意味は？")
                    .font(TVTheme.font(14))
                    .foregroundStyle(TVTheme.secondary)
                Text(question.term.term)
                    .font(TVTheme.displayFont(32, relativeTo: .title))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
        }

        VStack(spacing: 10) {
            ForEach(question.choices, id: \.self) { choice in
                answerButton(choice, correctAnswer: question.term.explanation)
            }
        }

        if quiz.selectedAnswer != nil {
            Button(quiz.currentIndex + 1 == quiz.questions.count ? "結果を見る" : "次の問題") {
                quiz.advance()
                beginQuestion()
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private func answerButton(_ choice: String, correctAnswer: String) -> some View {
        let selected = quiz.selectedAnswer == choice
        let revealed = quiz.selectedAnswer != nil
        let isCorrect = revealed && choice == correctAnswer
        let isWrong = selected && !isCorrect
        return Button {
            updateAnswerClock(running: false)
            quiz.select(choice, elapsed: activeAnswerTime)
            if let result = quiz.result { onComplete(result.title) }
        } label: {
            HStack(spacing: 10) {
                Text(choice)
                    .font(TVTheme.font(16))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if isCorrect || isWrong {
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(isCorrect ? TVTheme.cyan : TVTheme.pink)
                        .accessibilityHidden(true)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .background(isCorrect ? TVTheme.lime : isWrong ? TVTheme.pink.opacity(0.1) : TVTheme.panel,
                        in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(TVTheme.ink.opacity(0.2)))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(revealed)
        .accessibilityValue(isCorrect ? "正解" : isWrong ? "不正解" : "")
    }

    @ViewBuilder
    private func results(_ result: VocabularyQuiz.Result) -> some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 10) {
                Text(result.title)
                    .font(TVTheme.displayFont(28, relativeTo: .title))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 6) {
                    LabeledContent("正答率", value: "\(result.accuracyPercent)%（\(result.correctCount)/\(result.questionCount)問）")
                    LabeledContent("回答時間", value: TVTheme.duration(result.answerTime.rounded(.up)))
                    LabeledContent("最長連続正解", value: "\(result.longestStreak)問")
                }
                .font(TVTheme.font(15))
            }
        }

        Button("もう一度") {
            quiz = VocabularyQuiz()
            beginQuestion()
        }
        .buttonStyle(PrimaryButtonStyle())

        ForEach(quiz.answers.indices, id: \.self) { index in
            let term = quiz.questions[index].term
            let isCorrect = quiz.answers[index] == term.explanation
            VStack(alignment: .leading, spacing: 6) {
                Label(term.term, systemImage: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(TVTheme.displayFont(17, relativeTo: .headline))
                    .foregroundStyle(isCorrect ? TVTheme.cyan : TVTheme.pink)
                    .accessibilityLabel("\(term.term)、\(isCorrect ? "正解" : "不正解")")
                Text(term.explanation)
                    .font(TVTheme.font(15))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private func beginQuestion() {
        questionStartedAt = nil
        activeAnswerTime = 0
        updateAnswerClock(running: scenePhase == .active)
    }

    private func updateAnswerClock(running: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        if running, quiz.currentQuestion != nil, quiz.selectedAnswer == nil {
            if questionStartedAt == nil { questionStartedAt = now }
        } else if let startedAt = questionStartedAt {
            activeAnswerTime += now - startedAt
            questionStartedAt = nil
        }
    }
}
