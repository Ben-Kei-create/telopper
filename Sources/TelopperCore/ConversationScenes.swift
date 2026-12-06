/// Short, fictional situations for each combination of the two leading traits.
enum ConversationScenes {
    static func title(for axes: Set<ConversationAxis>, words: [String]) -> String? {
        guard let scenes = scenesByAxis[axes], !scenes.isEmpty else { return nil }

        // A fixed hash keeps the choice stable across launches and word order.
        var hash: UInt64 = 14_695_981_039_346_656_037
        for word in words.sorted() {
            for byte in word.utf8 {
                hash = (hash ^ UInt64(byte)) &* 1_099_511_628_211
            }
            hash = (hash ^ 0xff) &* 1_099_511_628_211
        }
        let index = Int((hash ^ (hash >> 32)) % UInt64(scenes.count))
        return scenes[index]
    }

    static let scenesByAxis: [Set<ConversationAxis>: [String]] = [
        [.expertise, .analysis]: [
            "科学館の質問タイム", "研究室の白板",
            "スープの味くらべ", "修理屋の謎解き"
        ],
        [.expertise, .ideas]: [
            "傘の発明教室", "町工場の試作品",
            "未来の台所", "発明部の部品箱"
        ],
        [.expertise, .planning]: [
            "パン屋の朝会", "撮影前の段取り",
            "観測前の機材点検", "本番前の楽屋"
        ],
        [.expertise, .empathy]: [
            "新人と工房の休憩", "放課後の職員室",
            "はじめての工作教室", "職人の失敗談"
        ],
        [.expertise, .humor]: [
            "専門用語の大喜利", "実験の失敗談",
            "架空商品の実演販売", "職人たちの鑑定会"
        ],
        [.expertise, .curiosity]: [
            "博物館の裏側ツアー", "虫眼鏡の理科室",
            "質問だらけの見学会", "夜の天文台"
        ],
        [.expertise, .relaxation]: [
            "湯上がりの珈琲談義", "盆栽を眺める縁側",
            "夕暮れの工房", "休日の試聴室"
        ],
        [.analysis, .ideas]: [
            "台所の試作会", "切り抜き推理部",
            "古地図の寄り道", "脚本部屋の別エンド"
        ],
        [.analysis, .planning]: [
            "終電の作戦会議", "宝探しの前夜",
            "幹事の予算会議", "文化祭の反省会"
        ],
        [.analysis, .empathy]: [
            "放課後の伝言確認", "喫茶店の悩み相談",
            "帰り道の振り返り", "あの日の答え合わせ"
        ],
        [.analysis, .humor]: [
            "プリン事件の推理会", "漫才のオチ検証",
            "ジンクスの答え合わせ", "探偵ごっこの食卓"
        ],
        [.analysis, .curiosity]: [
            "図書室の暗号解読", "夢のつじつま会議",
            "古い写真の謎", "学校の探偵部"
        ],
        [.analysis, .relaxation]: [
            "夜更けの映画考察", "帰りの列車で反省会",
            "喫茶店の豆くらべ", "縁側の雲観察"
        ],
        [.ideas, .planning]: [
            "お化け屋敷の企画会", "一夜かぎりの映画館",
            "持ち寄り会の前夜", "新番組の企画会議"
        ],
        [.ideas, .empathy]: [
            "放課後の寄せ書き", "祖母へのサプライズ",
            "絵本の続きの読書会", "悩みを語る夜"
        ],
        [.ideas, .humor]: [
            "大喜利の楽屋", "架空家電のCM会議",
            "映画の続編ごっこ", "深夜の台所で寸劇"
        ],
        [.ideas, .curiosity]: [
            "放課後の探検部", "路地の名前当て",
            "宇宙人との会見", "蚤の市の古道具談義"
        ],
        [.ideas, .relaxation]: [
            "日曜カフェの落書き", "宿で架空の店づくり",
            "湯上がりに家の設計", "ソファで作詞"
        ],
        [.planning, .empathy]: [
            "同窓会の幹事会", "駅でお迎え会議",
            "旅行のしおり作り", "内緒の誕生日会議"
        ],
        [.planning, .humor]: [
            "ドッキリ作戦会議", "遅刻の言い訳会議",
            "会計係のボケ会議", "冗談企画の進行表"
        ],
        [.planning, .curiosity]: [
            "知らない駅への遠足", "開館前の作戦会議",
            "市場の食材探し", "探検隊の寄り道会議"
        ],
        [.planning, .relaxation]: [
            "昼寝優先の旅会議", "日曜朝の予定決め",
            "おやつ優先の遠足", "カフェの延長戦"
        ],
        [.empathy, .humor]: [
            "終電前の励まし漫才", "同窓会の失敗談",
            "ファミレスの笑い相談", "打ち上げの名場面集"
        ],
        [.empathy, .curiosity]: [
            "夜更けの近況交換", "祖父のアルバム",
            "相席で趣味談義", "旅の宿の朝食"
        ],
        [.empathy, .relaxation]: [
            "ソファのお茶会", "近況報告の寄り道",
            "ゆっくり話す帰り道", "湯上がりの近況報告"
        ],
        [.humor, .curiosity]: [
            "変な看板ツアー", "深夜の珍解答クイズ",
            "修学旅行の珍土産", "給食のあだ名会議"
        ],
        [.humor, .relaxation]: [
            "深夜ラジオ", "縁側のゆるい対決",
            "浴衣で小声の漫才", "こたつのあるある話"
        ],
        [.curiosity, .relaxation]: [
            "カフェの小さな探検", "行き先未定の路線バス",
            "散歩途中の古本屋", "ベンチで犬の名前当て"
        ],
        [.expertise]: ["工房の道具談義", "専門書を読む常連席"],
        [.analysis]: ["映画の伏線検証会", "白板の原因究明"],
        [.ideas]: ["喫茶店の発明メモ", "色鉛筆の試作品"],
        [.planning]: ["旅行前夜の持ち物確認", "文化祭の担当決め"],
        [.empathy]: ["駅前の長話", "友達との帰り道"],
        [.humor]: ["深夜番組の楽屋", "正解のないクイズ大会"],
        [.curiosity]: ["図鑑をめくる読書室", "路地裏のミニ探検"],
        [.relaxation]: ["日曜の喫茶店", "湯上がりの休憩室"]
    ]
}
