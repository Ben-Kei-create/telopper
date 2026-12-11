public struct VocabularyQuiz: Sendable {
    public struct Question: Sendable {
        public let term: GlossaryTerm
        public let choices: [String]
    }

    private static let questionsPerGroup = [2, 2, 1]
    public static let questionCount = questionsPerGroup.reduce(0, +)
    public let questions: [Question]
    public private(set) var currentIndex = 0
    public private(set) var answers: [String] = []

    public var currentQuestion: Question? {
        questions.indices.contains(currentIndex) ? questions[currentIndex] : nil
    }

    public var selectedAnswer: String? {
        answers.indices.contains(currentIndex) ? answers[currentIndex] : nil
    }

    public var correctCount: Int {
        zip(questions, answers).filter { $0.0.term.explanation == $0.1 }.count
    }

    public init() {
        let catalog = GlossaryCatalog()
        questions = zip(Self.prompts, Self.questionsPerGroup).flatMap { group, count in
            group.compactMap { prompt -> Question? in
                guard let term = catalog.terms.first(where: { $0.id == prompt.term }) else { return nil }
                let choices = ([term.explanation] + prompt.distractors).shuffled()
                return Question(term: term, choices: choices)
            }
            .shuffled()
            .prefix(count)
        }
    }

    public mutating func select(_ choice: String) {
        guard let currentQuestion, selectedAnswer == nil, currentQuestion.choices.contains(choice) else { return }
        answers.append(choice)
    }

    public mutating func advance() {
        guard selectedAnswer != nil else { return }
        currentIndex += 1
    }

    private static let prompts: [[(term: String, distractors: [String])]] = [
        [
            ("余韻", ["出来事が始まる前に、胸にわいてくる期待。", "何度も聞いて、耳に慣れていくこと。"]),
            ("面影", ["人前でだけ見せる表情や態度。", "これからなりたい自分の理想の姿。"]),
            ("一期一会", ["毎年同じ日に、同じ相手と会うこと。", "初めての場所で、偶然知り合いに会うこと。"]),
            ("臨機応変", ["何が起きても最初の方針を守り通すこと。", "急な変更に備えて、手順を一つに決めておくこと。"])
        ],
        [
            ("腑に落ちる", ["言いたかったことを忘れてしまうこと。", "気が進まないまま相手の意見に従うこと。"]),
            ("杞憂", ["済んだことを後から悔やむこと。", "根拠もなく、うまくいくと思い込むこと。"]),
            ("俯瞰", ["一か所を拡大し、細部を調べること。", "自分がその場にいたときの視点で見ること。"]),
            ("推敲", ["文章から誤字や脱字だけを取り除くこと。", "長い文章を読み、要点だけを抜き出すこと。"])
        ],
        [
            ("逡巡", ["確信を持って、すぐに決断すること。", "決めた目標に向けて少しずつ進むこと。"]),
            ("敷衍", ["要点を絞り、内容を短くまとめること。", "相手の説の誤りを根拠を挙げて示すこと。"]),
            ("辟易", ["思わぬ知らせに、うれしくなること。", "迷っていたことをようやく受け入れること。"]),
            ("僥倖", ["積み重ねた努力が、予定どおり実ること。", "今後よいことが起きそうな予感。"]),
            ("斟酌", ["これまでの決まりを一律に当てはめること。", "話し合う前に自分の意見を断定すること。"])
        ]
    ]
}
