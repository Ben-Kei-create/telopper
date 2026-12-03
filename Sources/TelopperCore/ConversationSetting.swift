/// Optional setting clues, separate from the radar's word traits.
public enum ConversationSetting: String, Codable, Sendable {
    case school, kitchen, stage

    public var title: String {
        switch self {
        case .school: return "学校"
        case .kitchen: return "台所"
        case .stage: return "舞台裏"
        }
    }

    static func strongest(in terms: [GlossaryTerm]) -> Self? {
        var counts: [Self: Int] = [:]
        for term in terms {
            if let setting = term.settingTag {
                counts[setting, default: 0] += 1
            }
        }

        guard let highest = counts.values.max(), highest >= 2, highest * 3 >= terms.count else {
            return nil
        }
        let leaders = counts.filter { $0.value == highest }
        return leaders.count == 1 ? leaders.first?.key : nil
    }

    func recap(for axis: ConversationAxis) -> String {
        let activity: String
        switch (self, axis) {
        case (.school, .expertise), (.school, .curiosity): activity = "理科の質問タイム"
        case (.school, .analysis): activity = "板書の答え合わせ"
        case (.school, .ideas): activity = "文化祭の企画会議"
        case (.school, .planning): activity = "学級会"
        case (.school, .empathy): activity = "放課後の相談"
        case (.school, .humor): activity = "休み時間の大喜利"
        case (.school, .relaxation): activity = "給食あとの雑談"
        case (.kitchen, .expertise), (.kitchen, .analysis): activity = "味の研究会"
        case (.kitchen, .ideas), (.kitchen, .curiosity): activity = "新メニューの試作"
        case (.kitchen, .planning): activity = "仕込みの打ち合わせ"
        case (.kitchen, .empathy), (.kitchen, .relaxation): activity = "夕飯どきの雑談"
        case (.kitchen, .humor): activity = "つまみ食い談義"
        case (.stage, .expertise), (.stage, .planning): activity = "本番前の打ち合わせ"
        case (.stage, .analysis), (.stage, .curiosity): activity = "演出の振り返り"
        case (.stage, .ideas), (.stage, .humor): activity = "即興ネタ会議"
        case (.stage, .empathy), (.stage, .relaxation): activity = "終演後のおしゃべり"
        }
        return "\(title)での\(activity)"
    }
}
