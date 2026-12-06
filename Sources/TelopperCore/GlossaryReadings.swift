extension GlossaryCatalog {
    /// Reviewed readings for original entries predating kana browsing. Readings are not aliases.
    static func applyingReviewedReading(_ term: GlossaryTerm) -> GlossaryTerm {
        guard term.metadata?.reading.isEmpty == true else { return term }
        let readings: [String: String] = [
            "サウナ": "さうな", "整う": "ととのう", "エモい": "えもい", "伏線": "ふくせん",
            "フラグ": "ふらぐ", "沼": "ぬま", "推し": "おし", "解像度": "かいぞうど",
            "リスケ": "りすけ", "コスパ": "こすぱ", "フルリモート": "ふるりもーと",
            "アサイン": "あさいん", "アジェンダ": "あじぇんだ", "ブレスト": "ぶれすと",
            "サブスク": "さぶすく", "メタ": "めた", "チル": "ちる", "ガチ": "がち",
            "バズる": "ばずる", "ドーパミン": "どーぱみん", "ルーティン": "るーてぃん",
            "デジャブ": "でじゃぶ", "ジンクス": "じんくす", "アンコール": "あんこーる",
            "アドリブ": "あどりぶ", "オチ": "おち", "大喜利": "おおぎり", "カンペ": "かんぺ",
            "テロップ": "てろっぷ", "リハーサル": "りはーさる", "逆光": "ぎゃっこう",
            "画角": "がかく", "リズム": "りずむ", "テンポ": "てんぽ", "ポモドーロ": "ぽもどーろ",
            "マルチタスク": "まるちたすく", "インプット": "いんぷっと", "アウトプット": "あうとぷっと",
            "フィードバック": "ふぃーどばっく", "デジタルデトックス": "でじたるでとっくす",
            "ミニマリスト": "みにまりすと", "アップサイクル": "あっぷさいくる",
            "カフェイン": "かふぇいん", "発酵": "はっこう", "うま味": "うまみ",
            "アルゴリズム": "あるごりずむ", "ワンチャン": "わんちゃん"
        ]
        var term = term
        if let reading = readings[term.id] { term.metadata?.reading = reading }
        return term
    }
}
