import Foundation

public struct VocabularyQuiz: Sendable {
    public struct Question: Sendable {
        public let term: GlossaryTerm
        public let choices: [String]
    }

    public struct Result: Sendable {
        public let correctCount: Int
        public let questionCount: Int
        public let answerTime: TimeInterval
        public let longestStreak: Int

        public var accuracyPercent: Int { Int((accuracy * 100).rounded()) }

        public var title: String {
            let averageSeconds = answerTime / Double(questionCount)
            let speed = min(1, max(0, (12 - averageSeconds) / 8))
            let consistency = Double(longestStreak) / Double(questionCount)
            // Accuracy carries most of the score. A quick guess alone earns at most 15 points.
            let score = 70 * accuracy + 15 * speed + 15 * consistency
            switch score {
            case 80...: return "ことばの見極めが鮮やかな人"
            case 70...: return "ことばの読み解きが得意な人"
            case 55...: return "ことば選びが堅実な人"
            default: return "ことばに好奇心旺盛な人"
            }
        }

        private var accuracy: Double { Double(correctCount) / Double(questionCount) }
    }

    private static let questionsPerGroup = [8, 7, 5]
    public static let questionCount = questionsPerGroup.reduce(0, +)
    public let questions: [Question]
    public private(set) var currentIndex = 0
    public private(set) var answers: [String] = []
    private var answerTime: TimeInterval = 0

    public var currentQuestion: Question? {
        questions.indices.contains(currentIndex) ? questions[currentIndex] : nil
    }

    public var selectedAnswer: String? {
        answers.indices.contains(currentIndex) ? answers[currentIndex] : nil
    }

    public var result: Result? {
        guard !questions.isEmpty, answers.count == questions.count else { return nil }
        var correctCount = 0
        var currentStreak = 0
        var longestStreak = 0
        for (question, answer) in zip(questions, answers) {
            if answer == question.term.explanation {
                correctCount += 1
                currentStreak += 1
                longestStreak = max(longestStreak, currentStreak)
            } else {
                currentStreak = 0
            }
        }
        return Result(correctCount: correctCount, questionCount: questions.count,
                      answerTime: answerTime, longestStreak: longestStreak)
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

    public mutating func select(_ choice: String, elapsed: TimeInterval) {
        guard let currentQuestion, selectedAnswer == nil, currentQuestion.choices.contains(choice) else { return }
        answers.append(choice)
        if elapsed.isFinite { answerTime += max(0, elapsed) }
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
            ("臨機応変", ["何が起きても最初の方針を守り通すこと。", "急な変更に備えて、手順を一つに決めておくこと。"]),
            ("十人十色", ["大勢の意見が一つにまとまること。", "同じ人でも、場面によって態度を変えること。"]),
            ("一石二鳥", ["二つの選択肢から一つだけを選ぶこと。", "少しずつ努力を積み重ねて成果を得ること。"]),
            ("差し支え", ["先のことを見越して準備しておくこと。", "お互いに手を貸し合って進めること。"]),
            ("すれ違い", ["離れていた人同士が、また会うこと。", "意見が違う人の話を聞き、折り合いをつけること。"]),
            ("葛藤", ["長く抱えていた不安が解けること。", "一つの考えに強く引きつけられること。"]),
            ("気兼ね", ["遠慮せずに自分の希望を伝えること。", "相手と気持ちが通じ合って安心すること。"])
        ],
        [
            ("腑に落ちる", ["言いたかったことを忘れてしまうこと。", "気が進まないまま相手の意見に従うこと。"]),
            ("杞憂", ["済んだことを後から悔やむこと。", "根拠もなく、うまくいくと思い込むこと。"]),
            ("俯瞰", ["一か所を拡大し、細部を調べること。", "自分がその場にいたときの視点で見ること。"]),
            ("推敲", ["文章から誤字や脱字だけを取り除くこと。", "長い文章を読み、要点だけを抜き出すこと。"]),
            ("本末転倒", ["準備した物事を、予定した順に進めること。", "途中で方針を改めて、大切な目的に戻ること。"]),
            ("手前味噌", ["自分の失敗を話して場を和ませること。", "身近な人に仕事を頼んで力を借りること。"]),
            ("収束", ["小さな動きが別の場所にも広がっていくこと。", "決まりかけた話が再びいくつもの案に分かれること。"]),
            ("移ろい", ["物事が同じ状態を保つこと。", "強い衝撃で、一瞬のうちに変わること。"]),
            ("周到", ["方針だけを決め、細かいことは後に任せる様子。", "手順をその場で考えながら進める様子。"]),
            ("含蓄", ["聞いたことをそのまま細かく写した記録。", "大事なことを分かりやすく並べた目次。"])
        ],
        [
            ("逡巡", ["確信を持って、すぐに決断すること。", "決めた目標に向けて少しずつ進むこと。"]),
            ("敷衍", ["要点を絞り、内容を短くまとめること。", "相手の説の誤りを根拠を挙げて示すこと。"]),
            ("辟易", ["思わぬ知らせに、うれしくなること。", "迷っていたことをようやく受け入れること。"]),
            ("僥倖", ["積み重ねた努力が、予定どおり実ること。", "今後よいことが起きそうな予感。"]),
            ("斟酌", ["これまでの決まりを一律に当てはめること。", "話し合う前に自分の意見を断定すること。"]),
            ("矜持", ["自分の判断をすべて他人に委ねる姿勢。", "人から受けた親切へのお礼の気持ち。"]),
            ("邂逅", ["約束の場所で相手を待ち続けること。", "親しかった人に別れを告げること。"]),
            ("諧謔", ["断定を避け、静かに事実を並べること。", "相手をたたえるために改まった言葉を使うこと。"]),
            ("茫然", ["考えがまとまり、自信を持って歩き出す様子。", "何かを成し遂げて、喜びがこみ上げる様子。"]),
            ("慇懃", ["相手を急かしながら、くだけた口調で話すこと。", "感情をあらわにし、大きな声で訴えること。"])
        ]
    ]
}
