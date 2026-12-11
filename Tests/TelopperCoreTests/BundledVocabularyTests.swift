import XCTest
@testable import TelopperCore

final class BundledVocabularyTests: XCTestCase {
    func testPublishedPacksReachTheActualDictionaryAndEncyclopedia() {
        let words = GlossaryCatalog.bundledVocabulary
        let catalog = GlossaryCatalog()
        XCTAssertEqual(words.count, 8760)
        XCTAssertEqual(catalog.terms.count, 8942)
        XCTAssertEqual(WordEncyclopedia(sessions: []).totalCount, catalog.terms.count)
        for term in words {
            XCTAssertFalse(term.metadata?.reading.isEmpty ?? true, term.id)
            XCTAssertFalse(term.metadata?.sources.isEmpty ?? true, term.id)
            XCTAssertTrue((15...30).contains(term.explanation.count), term.id)
        }
        let bundledIDs = Set(words.map(\.id))
        for term in catalog.terms where bundledIDs.contains(term.id) {
            let example = term.requiresContext == true ? term.contextPhrases!.first! : "「\(term.term)」の話をした。"
            XCTAssertTrue(catalog.candidates(in: example).contains { $0.id == term.id }, term.id)
        }
    }

    func testHorrorWordsKeepOrdinaryAndMedicalMeaningsSeparate() {
        let catalog = GlossaryCatalog()
        let cases: [(String, String, String)] = [
            ("透視", "超能力の透視でカードを当てる。", "病院で胃の透視検査を受ける。"),
            ("バックルーム", "バックルームの都市伝説が怖い。", "商品の在庫はバックルームにある。"),
            ("亡霊", "怪談に出てくる亡霊の話をする。", "過去の体制の亡霊がよみがえる。"),
            ("肝を潰す", "予想外で肝を潰した。", "料理で魚の肝を潰す。"),
            ("肝を冷やす", "事故になりそうで肝を冷やした。", "魚の肝を冷やす。")
        ]
        for (term, positive, negative) in cases {
            XCTAssertTrue(catalog.candidates(in: positive).contains { $0.term == term }, positive)
            XCTAssertFalse(catalog.candidates(in: negative).contains { $0.term == term }, negative)
        }
        for term in ["座談会", "百物語", "心霊写真", "幽霊", "フォークホラー", "きさらぎ駅"] {
            XCTAssertTrue(catalog.candidates(in: "今日は「\(term)」の話をする。").contains { $0.term == term }, term)
        }
    }

    func testHealthAndBeautyWordsKeepOtherMeaningsSeparate() {
        let catalog = GlossaryCatalog()
        let unrelated = "山でクマを見た。笑いのツボが浅い。ささくれた心。マックス・プランクを読んだ。くすみカラーの服。ストレッチ素材のパンツ。"
        let contextTerms: Set<String> = ["クマ", "ツボ", "ささくれ", "プランク", "くすみ", "ストレッチ"]
        XCTAssertTrue(Set(catalog.candidates(in: unrelated).map(\.id)).isDisjoint(with: contextTerms))

        let related = "目の下にクマができた。足ツボが気になる。指にささくれができた。サイドプランクで体幹を鍛える。肌のくすみをカバーして、筋肉のストレッチもする。スポーツジムで筋力トレーニングをした。"
        XCTAssertTrue(Set(catalog.candidates(in: related).map(\.id)).isSuperset(of: contextTerms.union(["ジム", "筋トレ"])))
        for id in ["熱中症", "BMI", "二重瞼"] {
            XCTAssertTrue(catalog.terms.first { $0.id == id }?.excludedFromChallenge == true, id)
        }
    }

    func testDisasterAndDeliveryWordsMatchTheirSpecificForms() {
        let catalog = GlossaryCatalog()
        let alert = "レベル４土砂災害危険警報が出た。指定緊急避難場所と指定避難所を確認した。"
        let alerts = Set(catalog.candidates(in: alert).map(\.id))
        XCTAssertTrue(alerts.isSuperset(of: ["レベル4土砂災害危険警報", "指定緊急避難場所", "指定避難所"]))
        XCTAssertTrue(alerts.isDisjoint(with: ["避難所", "避難場所", "土砂災害警戒情報"]))

        let delivery = "不在連絡票にある荷物の保管期限を見た。配達の時間帯指定をして、元払いで送った。"
        let deliveryIDs = Set(catalog.candidates(in: delivery).map(\.id))
        XCTAssertTrue(deliveryIDs.isSuperset(of: ["不在票", "保管期限", "時間帯指定", "発払い"]))
        let other = "資料の保管期限を確認した。店内放送に時間帯指定を使う。"
        XCTAssertTrue(Set(catalog.candidates(in: other).map(\.id)).isDisjoint(with: ["保管期限", "時間帯指定"]))

        let authentication = "２段階認証を使う。別のサービスでは２要素認証を設定した。"
        XCTAssertTrue(Set(catalog.candidates(in: authentication).map(\.id)).isSuperset(of: ["二段階認証", "二要素認証"]))
    }

    func testCookingWordsMatchFoodMeaningsAndSpokenVariants() {
        let catalog = GlossaryCatalog()
        let cookingTerms: Set<String> = ["霜降り", "水切り", "面取り", "替え玉", "バイキング"]
        let unrelated = "霜降り肉を焼く。川で石の水切りをする。木材の面取りをする。替え玉受験のニュース。遊園地のバイキングに乗る。せいろそばを食べた。"
        let unrelatedIDs = Set(catalog.candidates(in: unrelated).map(\.id))
        XCTAssertTrue(unrelatedIDs.isDisjoint(with: cookingTerms.union(["蒸籠"])))

        let captions = "魚の霜降りをして、豆腐の水切りをする。大根の面取りも済ませた。ラーメンの替玉を頼む。朝食バイキングに行く。せいろで蒸す。"
        let words = Set(catalog.candidates(in: captions).map(\.id))
        XCTAssertTrue(words.isSuperset(of: cookingTerms.union(["蒸籠"])))
    }

    func testImportedDailyWordsKeepAliasesAndLiteralMeaningsSeparate() {
        let catalog = GlossaryCatalog()
        let words = Set(catalog.candidates(in: "ゲーセンからコンビニへ。シャーペンとメアドを確認した。").map(\.id))
        XCTAssertTrue(words.isSuperset(of: ["ゲームセンター", "コンビニ", "シャープペンシル", "メールアドレス"]))
        let literal = Set(catalog.candidates(in: "耳が痛い。骨が折れる。荷物を棚に上げる。大家の著作を読む。眼鏡橋を渡る。").map(\.id))
        XCTAssertTrue(literal.isDisjoint(with: ["耳が痛い", "骨が折れる", "棚に上げる", "大家", "眼鏡"]))
        let idioms = Set(catalog.candidates(in: "耳が痛い指摘だ。なかなか骨が折れる仕事だ。甘いものに目がない。大家さんに相談した。").map(\.id))
        XCTAssertTrue(idioms.isSuperset(of: ["耳が痛い", "骨が折れる", "目がない", "大家"]))
        XCTAssertTrue(catalog.terms.first { $0.id == "暗証番号" }?.excludedFromChallenge == true)
    }

    func testClaudeArtifactIdiomsAvoidNumbersAndProductLabels() {
        let catalog = GlossaryCatalog()
        let ordinary = Set(catalog.candidates(in: "十八番線で待つ。太鼓判という銘柄の話。").map(\.id))
        XCTAssertTrue(ordinary.isDisjoint(with: ["十八番", "太鼓判"]))
        let conversation = Set(catalog.candidates(in: "彼の十八番を聞こう。先生が太鼓判を押してくれた。二つ返事で引き受け、五月雨式に連絡した。年齢を鯖読んでるね。").map(\.id))
        XCTAssertTrue(conversation.isSuperset(of: ["十八番", "太鼓判", "二つ返事", "五月雨式", "鯖を読む"]))
        XCTAssertFalse(catalog.terms.contains { $0.id == "確信犯" })
    }

    func testReviewedArtifactWordsDistinguishFigurativeAndLiteralContexts() {
        let catalog = GlossaryCatalog()
        let literal = "望遠鏡で金星を見た。建物が炎上した。切符は二枚目、写真は三枚目だ。ソースが煮詰まる。折り紙付きの工作セット。"
        let literalTerms = Set(catalog.candidates(in: literal).map(\.id))
        XCTAssertTrue(literalTerms.isDisjoint(with: ["金星", "炎上", "二枚目", "三枚目", "煮詰まる", "折り紙付き"]))
        let figurative = "横綱から金星を挙げた。投稿が炎上した。二枚目俳優が三枚目の役を演じる。議論が煮詰まる。実力は折り紙付きだ。"
        let figurativeTerms = Set(catalog.candidates(in: figurative).map(\.id))
        XCTAssertTrue(figurativeTerms.isSuperset(of: ["金星", "炎上", "二枚目", "三枚目", "煮詰まる", "折り紙付き"]))
        XCTAssertTrue(catalog.candidates(in: "一目置いている人と腹を割って話そう。").contains { $0.id == "腹を割って話す" })
        for id in ["陽キャ", "陰キャ", "中二病", "親ガチャ"] {
            XCTAssertTrue(catalog.terms.first { $0.id == id }?.excludedFromChallenge == true, id)
        }
    }

    func testWorkVocabularyDoesNotExplainLiteralActionsAsOfficeJargon() {
        let catalog = GlossaryCatalog()
        let literal = "穴に落とし込む。ケーブルを巻き取っておく。ギアをシフトする。一見簡単そうに見える。トランポリンで腹落ちを練習する。上座部仏教と下座音楽の話。"
        let ids = Set(catalog.candidates(in: literal).map(\.id))
        XCTAssertTrue(ids.isDisjoint(with: ["落とし込む", "巻き取る", "シフト", "一見", "腹落ち", "上座", "下座"]))
        let work = "目標を日々の行動に落とし込む。その作業、こっちで巻き取ります。来週のシフト出した？この店は一見さんお断り。その説明で腹落ちした。部長には上座に座ってもらう。新人は下座に座る。"
        let workIDs = Set(catalog.candidates(in: work).map(\.id))
        XCTAssertTrue(workIDs.isSuperset(of: ["落とし込む", "巻き取る", "シフト", "一見", "腹落ち", "上座", "下座"]))
        XCTAssertFalse(catalog.candidates(in: "キャリアの棚卸しをした。").contains { $0.id == "棚卸し" })
        XCTAssertTrue(catalog.candidates(in: "今夜は店の棚卸しで残業だ。").contains { $0.id == "棚卸し" })
        XCTAssertTrue(catalog.candidates(in: "指差し確認を徹底しよう。").contains { $0.id == "指差し確認" })
        XCTAssertFalse(catalog.candidates(in: "指差呼称を行う。").contains { $0.id == "指差し確認" })
    }

    func testLifeVocabularySeparatesGiftsPlantsAndOtherWordMeanings() {
        let catalog = GlossaryCatalog()
        let negative = "庭に水引の花が咲いた。のしをつけて返す。ご飯を追い炊きする。委員会の報告を内見する。"
        let negativeIDs = Set(catalog.candidates(in: negative).map(\.id))
        XCTAssertTrue(negativeIDs.isDisjoint(with: ["水引", "熨斗", "追い焚き", "内見"]))
        let positive = "結び切りの水引を選ぶ。お歳暮に熨斗をつけてください。お風呂を追い焚きしておいて。土曜に部屋の内見に行く。礼金ゼロの物件を探す。"
        let positiveIDs = Set(catalog.candidates(in: positive).map(\.id))
        XCTAssertTrue(positiveIDs.isSuperset(of: ["水引", "熨斗", "追い焚き", "内見", "礼金"]))
        XCTAssertTrue(catalog.candidates(in: "2世帯住宅で暮らし、認め印を用意する。").contains { $0.id == "二世帯住宅" })
        XCTAssertTrue(catalog.candidates(in: "2世帯住宅で暮らし、認め印を用意する。").contains { $0.id == "認印" })
        XCTAssertFalse(catalog.candidates(in: "資産管理費を確認する。").contains { $0.id == "共益費" })
        XCTAssertTrue(catalog.terms.first { $0.id == "マイナンバー" }?.excludedFromChallenge == true)
    }

    func testChildcareAndSchoolWordsKeepOtherMeaningsSeparate() {
        let catalog = GlossaryCatalog()
        let negative = "はいはい、分かったよ。学童の人数を数える。味方の寝返りを恐れる。靴に滑り止めのゴムをつける。一夜漬けの白菜を食べる。長さの単位はメートル。PTAを原料にポリエステルを作る。卒アルで禁酒を始めた。"
        let negativeIDs = Set(catalog.candidates(in: negative).map(\.id))
        XCTAssertTrue(negativeIDs.isDisjoint(with: ["ハイハイ", "学童保育", "寝返り", "滑り止め", "一夜漬け", "単位", "PTA", "卒業アルバム"]))
        let positive = "ハイハイが上手になってきた。学童に預ける。赤ちゃんが寝返りできる。滑り止めに私立を受ける。テストは一夜漬けだ。語学の単位を落とした。PTAの役員になった。卒アルの写真を見る。"
        let positiveIDs = Set(catalog.candidates(in: positive).map(\.id))
        XCTAssertTrue(positiveIDs.isSuperset(of: ["ハイハイ", "学童保育", "寝返り", "滑り止め", "一夜漬け", "単位", "PTA", "卒業アルバム"]))
        XCTAssertFalse(catalog.terms.contains { $0.id == "追試" })
        XCTAssertTrue(catalog.terms.contains { $0.id == "追試験" })
        XCTAssertFalse(catalog.terms.first { $0.id == "教育実習" }!.aliases.contains("教育実習生"))
        for id in ["五月病", "過保護", "留年"] {
            XCTAssertTrue(catalog.terms.first { $0.id == id }?.excludedFromChallenge == true)
        }
    }

    func testNewKanjiWordsDoNotMatchInsideUnrelatedCompounds() {
        let catalog = GlossaryCatalog()
        for (negative, id) in [("食器棚を買った", "食器"), ("流体重量を測定した", "体重")] {
            XCTAssertFalse(catalog.candidates(in: negative).contains { $0.id == id })
        }
        XCTAssertTrue(catalog.candidates(in: "電車に乗った。人気があるね。").contains { $0.id == "電車" })
        XCTAssertFalse(catalog.candidates(in: "スーパーヒーロー").contains { $0.id == "スーパー" })
        XCTAssertTrue(catalog.candidates(in: "スーパーに寄ろう").contains { $0.id == "スーパー" })
    }

    func testMahjongNamesMatchTheirCommonSpokenForms() {
        let catalog = GlossaryCatalog()
        let captions = "ピンフでリーチをかけて、テンパイ。シャボ待ちでヒヤヒヤしたけど、門前ツモ。"
        let terms = Set(catalog.candidates(in: captions).map(\.id))
        XCTAssertTrue(terms.isSuperset(of: ["平和", "立直", "聴牌", "双碰待ち", "門前清自摸和"]))
        XCTAssertFalse(terms.contains("ツモ"))
        XCTAssertTrue(catalog.candidates(in: "最後にツモ！").contains { $0.id == "ツモ" })
    }

    func testTableGameMeaningsDoNotMatchEverydayHomonyms() {
        let catalog = GlossaryCatalog()
        let everyday = "平和を願って親と焼き鳥を食べた。鳥の鳴き声を聞いた。アプリをインストした。実験室のドラフトを使う。"
        let everydayTerms = Set(catalog.candidates(in: everyday).map(\.id))
        XCTAssertTrue(everydayTerms.isDisjoint(with: ["平和", "親", "焼き鳥", "鳴き", "インスト", "カードドラフト"]))
        XCTAssertTrue(everydayTerms.contains("ドラフト"))

        let tableTalk = "親番で焼き鳥ルールを確認した。ボドゲのインストが終わって、ボドゲのドラフトを始める。"
        let tableTerms = Set(catalog.candidates(in: tableTalk).map(\.id))
        XCTAssertTrue(tableTerms.isSuperset(of: ["親", "焼き鳥", "インスト", "カードドラフト"]))
        XCTAssertFalse(tableTerms.contains("ドラフト"))
    }

    func testEverydayProcedureTermsMatchCommonSpellings() {
        let catalog = GlossaryCatalog()
        let caption = "新ニーサのつみたて投資枠と源泉徴収票を確認する。育休中にケアマネージャーと話し、処方せんを持参した。"
        let terms = Set(catalog.candidates(in: caption).map(\.id))
        XCTAssertTrue(terms.isSuperset(of: ["新NISA", "つみたて投資枠", "源泉徴収票", "育児休業", "ケアマネジャー", "処方箋"]))
        XCTAssertFalse(terms.contains("源泉徴収"))
    }

    func testLaundryAndMusicWordsDistinguishCommonHomonyms() {
        let catalog = GlossaryCatalog()
        let fieldTerms: Set<String> = ["脱水", "サビ", "ブリッジ", "ベース", "キーボード", "セブンスコード"]
        let otherUses = "暑さで脱水になった。鉄のサビと歯のブリッジ、化粧のベースとパソコンのキーボードを調べた。"
        XCTAssertTrue(Set(catalog.candidates(in: otherUses).map(\.id)).isDisjoint(with: fieldTerms))

        let fieldUses = "洗濯機の脱水が終わった。曲のサビとブリッジを聴き、7thコードでベースを弾いた。キーボードで演奏した。"
        XCTAssertTrue(Set(catalog.candidates(in: fieldUses).map(\.id)).isSuperset(of: fieldTerms))
    }

    func testNewEverydayAliasesReachCanonicalEntries() {
        let catalog = GlossaryCatalog()
        let caption = "年末調整の異動申告書を確認し、レジの現金差異を調べた。ファミサポに頼み、入所不承諾通知書を受け取った。"
        let ids = Set(catalog.candidates(in: caption).map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["扶養控除等申告書", "過不足金", "ファミリーサポート", "入所保留通知書"]), "\(ids)")
    }

    func testTravelAndHarmonyMeaningsMatchTheirContexts() {
        let catalog = GlossaryCatalog()
        let caption = "鎌倉の長谷寺と鎌倉大仏を見た。ドミナントからトニックへ進む。サスフォーを弾いた。住宅ローン控除の調書方式を使った。"
        let ids = Set(catalog.candidates(in: caption).map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["長谷寺", "鎌倉大仏", "ドミナント", "トニック", "sus4", "調書方式"]), "\(ids)")

        let unrelated = "奈良の長谷寺に行く。トニックをジンに注ぐ。法人の異動申告書を提出した。クエン酸回路を学ぶ。"
        let unrelatedIDs = Set(catalog.candidates(in: unrelated).map(\.id))
        XCTAssertTrue(unrelatedIDs.isDisjoint(with: ["長谷寺", "トニック", "扶養控除等申告書", "クエン酸"]), "\(unrelatedIDs)")
    }

    func testPhilosophyBookTitlesStayDistinctFromGeneralMeanings() {
        let catalog = GlossaryCatalog()
        let books: Set<String> = ["『国家』", "『形而上学』", "『社会契約論』", "『嘔吐』", "『饗宴』"]
        let concepts: Set<String> = ["国家", "形而上学", "社会契約論"]
        let reading = "プラトンの『国家』、アリストテレスの形而上学、ルソーの社会契約論を読んだ。サルトルの嘔吐とプラトンの饗宴も読んだ。"
        let readingIDs = Set(catalog.candidates(in: reading).map(\.id))
        XCTAssertTrue(readingIDs.isSuperset(of: books), "\(readingIDs)")
        XCTAssertTrue(readingIDs.isDisjoint(with: concepts), "\(readingIDs)")

        let otherUses = "国家の仕組みと形而上学を学ぶ。社会契約説を比べる。嘔吐で通院した。アンリ・ルソーの絵を見た。"
        let otherIDs = Set(catalog.candidates(in: otherUses).map(\.id))
        XCTAssertTrue(otherIDs.isSuperset(of: concepts), "\(otherIDs)")
        XCTAssertTrue(otherIDs.isDisjoint(with: books.union(["ジャン＝ジャック・ルソー"])), "\(otherIDs)")
    }

    func testPhilosophersAndConceptsAcceptSpokenVariants() {
        let catalog = GlossaryCatalog()
        let caption = "ジャンポールサルトル、ミシェルフーコー、ジェレミーベンサム。パンタ・レイ、エウダイモニア、エイドスとヒュレー。"
        let ids = Set(catalog.candidates(in: caption).map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["サルトル", "フーコー", "ベンサム", "万物流転", "ユーダイモニア", "形相と質料"]), "\(ids)")
    }

    func testHobbesAndAlainTitlesUseTheirAuthorContext() {
        let catalog = GlossaryCatalog()
        let titles: Set<String> = ["『リヴァイアサン』", "『幸福論』"]
        let otherMeanings: Set<String> = ["レヴィアタン", "幸福論"]
        let titleIDs = Set(catalog.candidates(in: "ホッブズのリヴァイアサンとアランの幸福論を読んだ。").map(\.id))
        XCTAssertTrue(titleIDs.isSuperset(of: titles), "\(titleIDs)")
        XCTAssertTrue(titleIDs.isDisjoint(with: otherMeanings), "\(titleIDs)")

        let otherIDs = Set(catalog.candidates(in: "神話のリヴァイアサンを調べた。幸福論について話す。").map(\.id))
        XCTAssertTrue(otherIDs.isSuperset(of: otherMeanings), "\(otherIDs)")
        XCTAssertTrue(otherIDs.isDisjoint(with: titles), "\(otherIDs)")
    }

    func testPhilosophyPhrasesAcceptAliasesWithoutMatchingOtherSenses() {
        let catalog = GlossaryCatalog()
        let ids: Set<String> = ["エトムント・フッサール", "エポケー", "一者", "流出説", "モナド", "タブラ・ラサ", "不条理（カミュ）"]
        let phrases = "エドモンド・フッサールの判断中止。一者からの流出説。ライプニッツの単子、ロックの白紙状態、カミュの不条理。"
        let phraseIDs = Set(catalog.candidates(in: phrases).map(\.id))
        XCTAssertTrue(phraseIDs.isSuperset(of: ids), "\(phraseIDs)")
        XCTAssertFalse(phraseIDs.contains("不条理"), "\(phraseIDs)")

        let otherUses = "モナドを使って関数を組む。資料の流出説がある。計画は白紙状態だ。不条理な対応だ。"
        let otherIDs = Set(catalog.candidates(in: otherUses).map(\.id))
        XCTAssertTrue(otherIDs.isDisjoint(with: ids), "\(otherIDs)")
        XCTAssertTrue(otherIDs.contains("不条理"), "\(otherIDs)")
    }

    func testAdvancedTermsRequireRelevantContext() {
        let catalog = GlossaryCatalog()
        let fieldTerms: Set<String> = ["社会資本", "投影", "心理的昇華", "縁起", "クラ"]
        let everyday = "道路は社会資本だ。写真を投影する。ドライアイスが昇華する。縁起がいい。クラを吹く。"
        let everydayTerms = Set(catalog.candidates(in: everyday).map(\.id))
        XCTAssertTrue(everydayTerms.isDisjoint(with: fieldTerms))
        XCTAssertTrue(everydayTerms.contains("昇華"))

        let specialist = "社会関係資本を調べ、心理学の投影と昇華を学ぶ。仏教の縁起とクラ交換も出てきた。"
        let specialistTerms = Set(catalog.candidates(in: specialist).map(\.id))
        XCTAssertTrue(specialistTerms.isSuperset(of: fieldTerms))
        XCTAssertFalse(specialistTerms.contains("昇華"))
    }

    func testAdvancedConceptAliasesShareCanonicalEntries() throws {
        let catalog = GlossaryCatalog()
        let caption = "相互主観性と間主観性を学ぶ。コミュニタリアリズムと、我思う故に我ありも出てきた。"
        let terms = catalog.candidates(in: caption)
        let intersubjectivity = try XCTUnwrap(terms.first { $0.id == "間主観性" })
        XCTAssertEqual(catalog.occurrenceCount(of: intersubjectivity, in: caption), 2)
        XCTAssertTrue(Set(terms.map(\.id)).isSuperset(of: ["共同体主義", "我思う、ゆえに我あり"]))
    }

    func testFoundationalTermsMatchTheirMeaningInConversation() {
        let catalog = GlossaryCatalog()
        let discussion = "哲学で善と悪を考える。集団に同調する理由や、人間の尊厳も学ぶ。"
        let discussionTerms = Set(catalog.candidates(in: discussion).map(\.id))
        XCTAssertTrue(discussionTerms.isSuperset(of: ["哲学", "善", "悪", "同調現象", "人間の尊厳"]))
        XCTAssertFalse(discussionTerms.contains("人間"))

        let otherUses = "今日は体調が悪い。ラジオの周波数を同調させる。事故防止を意識した。"
        let otherTerms = Set(catalog.candidates(in: otherUses).map(\.id))
        XCTAssertTrue(otherTerms.isDisjoint(with: ["悪", "同調現象", "意識"]))
        XCTAssertTrue(catalog.candidates(in: "同調現象を調べる。").contains { $0.id == "同調現象" })
    }

    func testPhilosophyAndPsychologyTermsUseContext() {
        let catalog = GlossaryCatalog()
        let specialized: Set<String> = ["生成", "存在", "制度", "ミラーリング", "表象"]
        let everyday = "画像を生成した。近くに存在する。会社の制度を使い、スマホをミラーリングした。"
        XCTAssertTrue(Set(catalog.candidates(in: everyday).map(\.id)).isDisjoint(with: specialized))

        let fieldSpecific = "存在と生成を考える。政治制度を学び、心理学のミラーリングと心的表象を調べる。"
        XCTAssertTrue(Set(catalog.candidates(in: fieldSpecific).map(\.id)).isSuperset(of: specialized))
    }

    func testEthicsNamesShareCanonicalEntries() throws {
        let catalog = GlossaryCatalog()
        let caption = "バイオエシックスと生命倫理学を学ぶ。虚無主義とクリティカル・シンキングも調べる。"
        let terms = catalog.candidates(in: caption)
        let bioethics = try XCTUnwrap(terms.first { $0.id == "生命倫理" })
        XCTAssertEqual(catalog.occurrenceCount(of: bioethics, in: caption), 2)
        XCTAssertTrue(Set(terms.map(\.id)).isSuperset(of: ["ニヒリズム", "クリティカルシンキング"]))
    }

    func testClassicalPerformanceAndTravelMatchOnlyInTheirContexts() {
        let catalog = GlossaryCatalog()
        let ordinary = "顔の面を塗り直した。カイロを貼って、タイを焼いた。道成寺にお参りして羽衣を買った。"
        let ordinaryTerms = Set(catalog.candidates(in: ordinary).map(\.id))
        let ambiguous: Set<String> = ["面", "カイロ", "タイ", "道成寺", "羽衣"]
        XCTAssertTrue(ordinaryTerms.isDisjoint(with: ambiguous))

        let specialized = "能の面を見る。能の道成寺と能の羽衣を観た。タイに旅行して、エジプトのカイロにも行った。"
        let specializedTerms = Set(catalog.candidates(in: specialized).map(\.id))
        XCTAssertTrue(specializedTerms.isSuperset(of: ambiguous))
    }

    func testLanguageVocabularyConsolidatesAliasesAndDistinguishesMeanings() {
        let catalog = GlossaryCatalog()
        let language = "中間言語の化石化を調べた。教師のリキャストとアウトプット仮説を学び、シラブルを数えた。"
        let languageTerms = Set(catalog.candidates(in: language).map(\.id))
        XCTAssertTrue(languageTerms.isSuperset(of: ["化石化", "訂正リキャスト", "産出仮説", "音節"]))
        XCTAssertFalse(languageTerms.contains("リキャスト"))

        let ordinary = "化石化した骨を見た。エンジンから異音がした。ゲームの技のリキャストが長い。"
        let ordinaryTerms = Set(catalog.candidates(in: ordinary).map(\.id))
        XCTAssertTrue(ordinaryTerms.isDisjoint(with: ["化石化", "異音", "訂正リキャスト"]))
        XCTAssertTrue(ordinaryTerms.contains("リキャスト"))
    }

    func testStageAndMakeupMeaningsRequireContext() {
        let catalog = GlossaryCatalog()
        let everyday = "上手に歌ったけど、絵は下手。新しい枕を買った。会社の主任に動画のハイライトを見せた。"
        let everydayTerms = Set(catalog.candidates(in: everyday).map(\.id))
        let ambiguous: Set<String> = ["上手", "下手", "マクラ", "主任", "ハイライト"]
        XCTAssertTrue(everydayTerms.isDisjoint(with: ambiguous))

        let specialist = "舞台上手にバミリを貼る。下手袖から出た噺家が寄席のトリ。落語の枕が始まった。頬にハイライトを入れる。"
        let specialistTerms = Set(catalog.candidates(in: specialist).map(\.id))
        XCTAssertTrue(specialistTerms.isSuperset(of: ambiguous.union(["バミリ"])))
    }

    func testTrpgAndRacingMeaningsKeepExistingEverydayWords() {
        let catalog = GlossaryCatalog()
        let games = "TRPGのGMがキャラシを確認した。ダイスでクリティカルが出た。競馬の本命は三番。"
        let gameTerms = Set(catalog.candidates(in: games).map(\.id))
        XCTAssertTrue(gameTerms.isSuperset(of: ["GM", "キャラクターシート", "クリティカル判定", "競馬の本命"]))
        XCTAssertTrue(gameTerms.isDisjoint(with: ["クリティカル", "本命"]))

        let everyday = "クリティカルな障害が出た。本命はあの人だ。"
        let everydayTerms = Set(catalog.candidates(in: everyday).map(\.id))
        XCTAssertTrue(everydayTerms.isSuperset(of: ["クリティカル", "本命"]))
        XCTAssertTrue(everydayTerms.isDisjoint(with: ["クリティカル判定", "競馬の本命"]))
    }

    func testGameAndFilmMeaningsRequireTheirOwnContext() {
        let catalog = GlossaryCatalog()
        let ambiguousTerms: Set<String> = ["HP", "天井", "パン", "透視図法", "テロップの座布団"]
        let everyday = "HPに掲載した。天井を掃除して、パンを買った。哲学者パースの記号論を学んだ。座布団を敷いた。"
        XCTAssertTrue(Set(catalog.candidates(in: everyday).map(\.id)).isDisjoint(with: ambiguousTerms))

        let industry = "HPゲージが見えた。ガチャの天井まで引いた。カメラをパンした。漫画のパースを習った。テロップの座布団を置く。"
        XCTAssertTrue(Set(catalog.candidates(in: industry).map(\.id)).isSuperset(of: ambiguousTerms))
    }

    func testHeiseiWordsUseReleaseAndTrendDatesInTheEncyclopedia() throws {
        let catalog = GlossaryCatalog()
        let caption = "セガサターンで遊んだ。チョベリバ。センター問合せしてみる。"
        let words = catalog.candidates(in: caption)
        let console = try XCTUnwrap(words.first { $0.id == "セガサターン" })
        XCTAssertEqual(console.era, .heisei)
        XCTAssertEqual(console.metadata?.associatedYears, [1994])
        XCTAssertTrue(VocabularyTimeline.trendYears(in: console).isEmpty)
        XCTAssertEqual(VocabularyTimeline.generationDistance(for: console, birthDecade: 1970, currentYear: 2026), 4)
        let slang = try XCTUnwrap(words.first { $0.id == "チョベリバ" })
        XCTAssertEqual(slang.era, .heisei)
        XCTAssertEqual(VocabularyTimeline.trendYears(in: slang), [1996])
        XCTAssertTrue(words.contains { $0.id == "センター問い合わせ" })
    }

    func testHeiseiVocabularyProtectsAmbiguousPhrasesAndProductNames() {
        let catalog = GlossaryCatalog()
        let everyday = catalog.candidates(in: "売上は35億。パラパラ漫画を描く。ありのままでいいよ。").map(\.id)
        XCTAssertTrue(Set(everyday).isDisjoint(with: ["35億", "パラパラ", "ありのままで"]))
        let eras = catalog.candidates(in: "ディスコでパラパラを踊った。ブルゾンちえみの35億を思い出す。").map(\.id)
        XCTAssertTrue(Set(eras).isSuperset(of: ["パラパラ", "35億"]))

        let devices = catalog.candidates(in: "Wii Uで遊んだ。プレステ2もあった。着うたフルも聴いた。").map(\.id)
        XCTAssertTrue(Set(devices).isSuperset(of: ["Wii U", "PlayStation 2", "着うたフル"]))
        XCTAssertTrue(Set(devices).isDisjoint(with: ["Wii", "PlayStation", "着うた"]))
    }

    func testProvidedVocabularyMatchesTechnicalAndLiteraryTerms() {
        let catalog = GlossaryCatalog()
        let text = "相見積りを取った。検索拡張生成を試す。陽否陰述と擬物表現を使う。幾望の月を眺めた。"
        let ids = Set(catalog.candidates(in: text).map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["相見積もり", "RAG", "陽否陰述", "擬物表現", "幾望"]))

        let literal = "パンくずを拾った。野球でボールを投げる。BSで音楽を聴こう。"
        let literalIDs = Set(catalog.candidates(in: literal).map(\.id))
        XCTAssertTrue(literalIDs.isDisjoint(with: ["パンくず", "ボールを投げる", "BS"]))

        let business = "サイトのパンくずを見直す。先方にボールを投げる。決算のBSを見る。"
        let businessIDs = Set(catalog.candidates(in: business).map(\.id))
        XCTAssertTrue(businessIDs.isSuperset(of: ["パンくず", "ボールを投げる", "BS"]))
    }

    func testStoryVocabularyMatchesAliasesAndMeaningSpecificPhrases() {
        let catalog = GlossaryCatalog()
        let fiction = "デウスエクスマキナが別の世界線に現れる。転移魔法だ。"
        XCTAssertTrue(Set(catalog.candidates(in: fiction).map(\.id)).isSuperset(of: ["デウス・エクス・マキナ", "世界線", "転移"]))

        let ordinary = "工業の歴史について聞く。オラクルのデータベースで調べる。病変が転移した話を読む。"
        XCTAssertTrue(Set(catalog.candidates(in: ordinary).map(\.id)).isDisjoint(with: ["業", "オラクル", "転移"]))
    }

    func testMythologyAndLiteratureMatchesLeaveEverydayHomonymsAlone() {
        let catalog = GlossaryCatalog()
        let everyday = "ヘラで砂糖を100グラム混ぜる。この歌は神曲。土星の衛星タイタンを調べる。"
        XCTAssertTrue(Set(catalog.candidates(in: everyday).map(\.id)).isDisjoint(with: ["ヘラ", "グラム", "神曲", "タイタン"]))

        let traditions = "女神ヘラ。雷神トールと魔剣グラム。ダンテの『神曲』を読む。ソロモンの七十二柱。"
        let ids = Set(catalog.candidates(in: traditions).map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["ヘラ", "トール", "グラム", "神曲", "72柱"]))
        XCTAssertEqual(catalog.candidates(in: "彦星を観測した。").first { $0.id == "アルタイル" }?.category, .nature)
    }

    func testJapaneseMythologyAndConversationPhrasesReachTheCatalog() {
        let catalog = GlossaryCatalog()
        let caption = "天照大神と草薙の剣。ユーチューブで動物の動画を見た。お手数をおかけしますが、ご教示ください。"
        let ids = Set(catalog.candidates(in: caption).map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["アマテラス", "天叢雲剣", "YouTube", "動物の動画", "お手数をおかけいたしますが", "ご教示"]))

        let everyday = "カレーのルーを用意した。海軍のガープを見た。木星はジュピターと呼ばれる。"
        XCTAssertTrue(Set(catalog.candidates(in: everyday).map(\.id)).isDisjoint(with: ["ルー", "ガープ", "ジュピター"]))
        let mythology = "ルーの槍。悪魔ガープ。雷神ジュピター。"
        XCTAssertTrue(Set(catalog.candidates(in: mythology).map(\.id)).isSuperset(of: ["ルー", "ガープ", "ジュピター"]))
    }

    func testScienceAndEverydayHomonymsReachTheirOwnEntries() {
        let catalog = GlossaryCatalog()
        for (caption, expected, excluded) in [
            ("カレーのルーを溶かす。", "ルウ", "ルー"),
            ("ケルト神話のルーの槍。", "ルー", "ルウ"),
            ("森林のクライマックス群集を調べる。", "クライマックス群集", "クライマックス"),
            ("物語のクライマックスを読む。", "クライマックス", "クライマックス群集"),
            ("フィッシングメールに注意する。", "フィッシング", "釣り"),
            ("海でフィッシングをした。", "釣り", "フィッシング"),
        ] {
            let ids = Set(catalog.candidates(in: caption).map(\.id))
            XCTAssertTrue(ids.contains(expected), caption)
            XCTAssertFalse(ids.contains(excluded), caption)
        }
    }

    func testSensitiveVocabularyCanBeLookedUpWithoutBecomingAChallengePrompt() throws {
        let catalog = GlossaryCatalog()
        let word = try XCTUnwrap(catalog.candidates(in: "自死についての報道を読んだ。").first { $0.id == "自死" })
        XCTAssertEqual(word.excludedFromChallenge, true)
        XCTAssertTrue(WordEncyclopedia(sessions: [], catalog: catalog).entries.contains { $0.id == word.id })

        let safe = GlossaryTerm(term: "木漏れ日", explanation: "木々の間を抜ける日差し。")
        let challenge = WordChallenge(terms: [word, safe], knownTerms: [])
        XCTAssertEqual(challenge.targets.map(\.id), [safe.id])
    }

    func testRareSpellingsAndSlangStayDistinctFromHomonymsAndLongerTerms() {
        let catalog = GlossaryCatalog()
        for (caption, expected, excluded) in [
            ("鯖の塩焼きを食べる。", "鯖", nil),
            ("この鯖は重い。さばを読む。", nil, "鯖"),
            ("海月を見た。", "海月", nil),
            ("くらげに似てる。", nil, "海月"),
            ("冷笑学校の動画を見た。", "冷笑学校", "冷笑"),
            ("ゲーム&ウオッチで遊んだ。", "ゲーム＆ウオッチ", nil),
            ("スーパーマリオブラザーズ３で遊ぶ。", nil, "スーパーマリオブラザーズ")
        ] as [(String, String?, String?)] {
            let matches = Set(catalog.candidates(in: caption).map(\.id))
            if let expected { XCTAssertTrue(matches.contains(expected), caption) }
            if let excluded { XCTAssertFalse(matches.contains(excluded), caption) }
        }
    }

    func testNewSettingAndEraCluesReachConversationSummary() throws {
        let catalog = GlossaryCatalog()
        let start = Date(timeIntervalSince1970: 0)
        let session = RecordingSession(
            startedAt: start, endedAt: start.addingTimeInterval(15), style: .variety,
            segments: [.init(text: "出席簿と通知表を見た。", startTime: 0, endTime: 15)],
            telops: []
        )
        let summary = try XCTUnwrap(ConversationSummary.make(for: session, catalog: catalog))
        XCTAssertTrue(summary.title.hasPrefix("学校での"), summary.title)

        let retro = try XCTUnwrap(catalog.terms.first { $0.id == "ゲーム＆ウオッチ" })
        XCTAssertEqual(retro.periodTag, .eighties)
        XCTAssertEqual(retro.metadata?.associatedYears, [1980])
        XCTAssertTrue(VocabularyTimeline.trendYears(in: retro).isEmpty)
        let slang = try XCTUnwrap(catalog.terms.first { $0.id == "冷笑" })
        XCTAssertEqual(VocabularyTimeline.trendYears(in: slang), [2026])
    }

    func testRakugoTermsRequireStageContextWhenTheSpellingIsAmbiguous() {
        let catalog = GlossaryCatalog()
        let unrelated = "マクラを買い替えた。主任に報告した。前座のバンドを聴いた。猫の皿を洗った。"
        let unrelatedIDs = Set(catalog.candidates(in: unrelated).map(\.id))
        XCTAssertTrue(unrelatedIDs.isDisjoint(with: ["マクラ", "主任", "前座", "猫の皿"]))

        let performance = "落語のマクラ、寄席の主任、前座修業、落語の猫の皿。お後がよろしいようで。"
        let performanceIDs = Set(catalog.candidates(in: performance).map(\.id))
        XCTAssertTrue(performanceIDs.isSuperset(of: ["マクラ", "主任", "前座", "猫の皿", "おあとがよろしいようで"]))
        XCTAssertTrue(catalog.candidates(in: "まんじゅう怖い").contains { $0.id == "饅頭こわい" })
    }

    func testClassicalQuotationsMatchVariantTranscriptsWithoutCountingTheGlossTwice() {
        let catalog = GlossaryCatalog()
        for (caption, expected) in [
            ("春は曙。", "春はあけぼの"),
            ("今は昔、竹取の翁というものありけり。", "今は昔"),
            ("いとをかし。", "をかし")
        ] {
            XCTAssertTrue(catalog.candidates(in: caption).contains { $0.id == expected }, caption)
        }
        let quotation = catalog.candidates(in: "心にうつりゆくよしなしごとを。").map(\.id)
        XCTAssertEqual(quotation, ["心にうつりゆくよしなし事"])
        XCTAssertTrue(catalog.candidates(in: "よしなしごとを、あれこれ書く。").contains { $0.id == "よしなし事" })
        XCTAssertFalse(catalog.candidates(in: "お菓子を食べよう。").contains { $0.id == "をかし" })
    }

    func testAozoraEntriesUseTheSameDictionaryAndProtectAmbiguousReadings() {
        let catalog = GlossaryCatalog()
        let caption = "畳の部屋に蚊帳をつるした。戸棚には更紗と硯箱があった。"
        XCTAssertTrue(Set(catalog.candidates(in: caption).map(\.id)).isSuperset(of: ["蚊帳", "更紗", "硯箱"]))
        XCTAssertTrue(catalog.candidates(in: "銀杏の葉が落ちた。").contains { $0.id == "銀杏" })
        XCTAssertFalse(catalog.candidates(in: "銀杏を煎って食べよう。").contains { $0.id == "銀杏" })
        XCTAssertFalse(catalog.candidates(in: "松尾芭蕉の句を読んだ。").contains { $0.id == "芭蕉" })
        XCTAssertTrue(catalog.candidates(in: "朋輩と働いた。話に含蓄がある。").contains { $0.id == "含蓄" })
        XCTAssertTrue(catalog.candidates(in: "何人たりとも立ち入れない。").contains { $0.id == "何人" })
        XCTAssertFalse(catalog.candidates(in: "今日は何人来る？").contains { $0.id == "何人" })
    }

    func testAozoraClothingAndSweetsMatchInContext() {
        let catalog = GlossaryCatalog()
        let caption = "着物の袂が揺れた。羽二重の手触りを確かめて、最中を食べた。"
        XCTAssertTrue(Set(catalog.candidates(in: caption).map(\.id)).isSuperset(of: ["袂", "羽二重", "最中"]))
        let otherwise = "橋の袂で工事の最中に、理想の色とマッチした。"
        XCTAssertTrue(Set(catalog.candidates(in: otherwise).map(\.id)).isDisjoint(with: ["袂", "最中", "燐寸"]))
        XCTAssertTrue(catalog.candidates(in: "マッチを擦った。").contains { $0.id == "燐寸" })
    }
}
