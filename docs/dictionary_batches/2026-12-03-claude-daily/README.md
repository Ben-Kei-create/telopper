# Claude入稿の登録記録

登録日：2026-12-04。7ファイルの候補180件を確認し、見出しの重複をまとめると129件。同じ語の異なる説明は比較して1件へ整えた。「おせち料理」は「おせち」の既存別名として統合し、「だし」はユーザー指定で「だし汁」へ変更。新規128語を登録し、既存173語と合わせて301語。

`received-01.json`〜`received-07.json` は受領したJSONの原文。提出者の出典確認や `needsReview` は、開発側の確認結果と区別する。同じbatchIdのファイルも別々に保存した。原文のSHA256と候補数は [accepted.json](accepted.json) のreceiptsへ記録。acceptedのentriesは修正後の採用データで、アプリ内の `GlossaryReviewedDailyVocabulary.swift` と対応する。利用者の音声や会話履歴は含まない。

## 採用時に直した点

- 字数は句読点を含め15〜30文字。説明は短い独自文へ編集し、出典の本文や画像は取り込まない。
- 「だし」は「好きだし」「私だし」などの接続表現を現行の照合だけで区別できない。ユーザーの指定で「だし汁」を見出しにし、別名は「だしじる」「出し汁」「出汁」。短い「だし」単独は照合しない。素材のうま味を水や湯に引き出す説明は[農水省のだしの解説](https://www.maff.go.jp/j/pr/aff/2611/spe1_01.html)で確認。
- 「真夏日／夏日」「真冬日／冬日」は、短い語の前に「真」が続く場合を除外。同じ字幕に別々に現れた夏日・真夏日は両方を数える。前方除外は正規化して索引に保持する。
- 梅雨入り・梅雨明け・空梅雨・菜種梅雨・梅雨の中休み、木枯らし1号、秋の長雨、土用の丑の日、残暑見舞いは短い語との同時発行を抑える。「平和食堂」「花見川」「花見たい」「共食い」「彼岸花」「みぞれ煮」「スーパー銭湯」「折り紙付き」なども個別に除外する。全文の意味を理解する判定ではないため、未知の固有名詞や比喩との混同は引き続き起こり得る。
- 十五夜を中秋の名月の別名にすると、他の月の十五夜まで同じ意味として集計されるため別名から除外。十五夜の説明と中秋の名月の説明を分け、必ず満月になるとは書かない。
- 冬至の昼の長さは北半球に限定。土用の丑の日を夏だけの暦日とは断定しない。七草がゆ・行事食は願いや風習として記し、健康効果を保証しない。
- 賞味期限・消費期限には未開封と表示の保存条件を含めた。ふるさと納税は条件・上限のある制度の概要にとどめ、税額計算や個別の税務助言はしない。
- 食べ物だから台所、古い行事だから昭和、といった推定タグは付けない。場面・時代の手がかりタグは今回null。会話タグは意味に合うものを1個以上とし、テストのために無関係な第2タグを付けない。
- 「キキクル」は大雨に関する危険度の分布と限定し、あらゆる災害を対象にするとは書かない。熱中症の情報は名称と仕組みの解説で、実際の警報・健康判断を行う機能ではない。
- 出典で未確認の「夕凪」の別名は今回は省略。入力側のunverified欄だけにある語は登録しない。他ファイルで候補として提出され、別の一次資料でも確認できた語は、その確認済みの候補を採用した。

## 開発側で確認した資料

2026-12-03〜04に本文、PDFの文章、記事画像の代替テキストを確認した。リンクだけ存在することや検索結果の見出しだけを、意味の確認とは扱わない。採用語に対応する最終URLはacceptedと各辞書項目のsourcesに保持。取得できなかった投稿元URLは、そのまま確認済みとして残さず、読めた別資料へ差し替えた。

| 対象 | 確認資料・確認した内容 |
|---|---|
| 天気・気温 | 気象庁の[降水](https://www.jma.go.jp/jma/kishou/know/yougo_hp/kousui.html)、[風](https://www.jma.go.jp/jma/kishou/know/yougo_hp/kaze.html)、[季節現象](https://www.jma.go.jp/jma/kishou/know/yougo_hp/kisetsu.html)、[気温・湿度](https://www.jma.go.jp/jma/kishou/know/yougo_hp/kion.html)、[時の用語](https://www.jma.go.jp/jma/kishou/know/yougo_hp/toki.html)。酷暑日を含む気温基準、熱帯夜の夜間の定義、梅雨・風・雪・時間帯を確認 |
| にわか雨・大雨 | [宇都宮大学の教材](https://agri.mine.utsunomiya-u.ac.jp/hpj/deptj/plaj/Labo/comparative/shower.html)で降り始め・持続時間、[気象庁の線状降水帯](https://www.jma.go.jp/jma/kishou/know/bosai/kishojoho_senjoukousuitai.html)で雨域の概要を確認 |
| 季節の初回現象 | [気象庁の木枯らし1号](https://www.jma.go.jp/jma/kids/kids/faq/a3_31.html)、[水戸地方気象台](https://www.jma-net.go.jp/mito/knowledge/kisetsu.html)で初霜・初氷の意味を確認。現在もすべてを観測・発表しているとは記さない |
| 暦・月 | 国立天文台の[二十四節気](https://eco.mtk.nao.ac.jp/koyomi/wiki/B5A8C0E12FC6F3BDBDBBCDC0E1B5A4A4C8A4CFA1A9.html)、[雑節](https://eco.mtk.nao.ac.jp/koyomi/wiki/B5A8C0E12FBBA8C0E1A4C8A4CFA1A9.html)、[七夕](https://eco.mtk.nao.ac.jp/koyomi/wiki/BCB7CDBC.html)、[中秋の名月](https://eco.mtk.nao.ac.jp/koyomi/wiki/C3E6BDA9A4CECCBEB7EEA4C8A4CF.html)、[十三夜](https://eco.mtk.nao.ac.jp/koyomi/wiki/C3E6BDA9A4CECCBEB7EEA4C8A4CF2FBDBDBBB0CCEB.html)、[月の呼称表](https://eco.mtk.nao.ac.jp/koyomi/wiki/C3E6BDA9A4CECCBEB7EEA4C8A4CF2FB7EEC2D4A4C1A4CFBDA9A4CBB8C2A4EB.html)、[国会図書館の暦](https://www.ndl.go.jp/koyomi/chapter3/s7.html)で時期・呼び名を確認 |
| 祝日 | [内閣府](https://www8.cao.go.jp/chosei/shukujitsu/gaiyou.html)の現行の名称・法定日・趣旨を確認。古い成人の日PDFだけを根拠にせず、成人年齢や式典の参加年齢は説明しない |
| 年中行事の食 | 農水省の[冬至・七草がゆ](https://www.maff.go.jp/hokuriku/safe/shokuiku/attach/pdf/poster_7-20.pdf)、[行事食](https://www.maff.go.jp/j/syokuiku/kodomo_navi/learn/event.html)、[節分・恵方巻](https://www.maff.go.jp/j/keikaku/syokubunka/culture/wagohan/articles/2301/spe13_04.html)、[おせち](https://www.maff.go.jp/j/keikaku/syokubunka/culture/wagohan/articles/2212/spe12_03.html)、[雑煮](https://www.maff.go.jp/j/keikaku/syokubunka/culture/wagohan/articles/2112/spe4_03.html)で食べる時期・意味・内容を確認。土用の丑の日は[統計局](https://www.stat.go.jp/data/kakei/topics/topics04.html)の暦・風習の説明も確認 |
| 食文化の記事 | 農水省の[年越しそば](https://www.maff.go.jp/j/pr/aff/2512/event04.html)、[十五夜・月見団子](https://www.maff.go.jp/j/pr/aff/2510/event03.html)、[精進料理](https://www.maff.go.jp/j/pr/aff/2508/event02.html)、[花見・桜餅](https://www.maff.go.jp/j/pr/aff/2604/event06.html)、[柊鰯](https://www.maff.go.jp/j/pr/aff/2602/event05.html)で記事画像の代替テキストを確認 |
| 食事の構成 | 農水省の[献立の型](https://www.maff.go.jp/j/keikaku/syokubunka/oishiiwashoku/article/16/)、[香の物](https://www.maff.go.jp/j/keikaku/syokubunka/oishiiwashoku/article/103/)、[和食](https://www.maff.go.jp/j/keikaku/syokubunka/ich/)、[共食・孤食](https://www.maff.go.jp/j/syokuiku/plan/4_plan/togo/html/part2.html)、[郷土料理](https://www.maff.go.jp/hokuriku/food/attach/pdf/wasyoku-75.pdf)、[食育](https://www.maff.go.jp/j/syokuiku/wpaper/r05_minna/html/part1.html)、[食事バランスガイド](https://www.maff.go.jp/j/pr/aff/2006/spe1_01.html)を確認 |
| 食品の期限・備蓄 | [広島県](https://www.pref.hiroshima.lg.jp/soshiki/58/kigenhyouji.html)の未開封・保存条件、農水省の[食品ロス](https://www.maff.go.jp/j/shokusan/recycle/syoku_loss/index.html)と[ローリングストック](https://www.maff.go.jp/hokuriku/safe/shokuiku/attach/pdf/poster_6-13.pdf)を確認 |
| 趣味・暮らし | [神奈川県のけん玉](https://www.pref.kanagawa.jp/documents/46123/11spin.pdf)、[筑波大学研究者の折り紙](https://mitani.cs.tsukuba.ac.jp/origami/main.html)、[農水省の盆栽](https://www.maff.go.jp/j/pr/aff/1702/spe2_01.html)、[JEEDのソロキャンプ教材](https://www.jeed.go.jp/location/shibu/kochi/abilympics/q2k4vk000004wes1-att/q2k4vk000004wevt.pdf)、[厚労省の銭湯](https://www.mhlw.go.jp/stf/seisakunitsuite/bunya/kenkou_iryou/kenkou/seikatsu-eisei/seikatsu-eisei04/04.html)、[国交省の置き配](https://www.mlit.go.jp/hakusyo/mlit/r06/hakusho/r07/html/n1213c09.html)、[国税庁のふるさと納税](https://www.nta.go.jp/taxes/shiraberu/taxanswer/shotoku/1155.htm)を確認 |
| 防災の名称 | [国土地理院](https://disaportal.gsi.go.jp/)のハザードマップ、[気象庁のキキクル](https://www.jma.go.jp/jma/kishou/know/bosai/riskmap.html)、[熱中症警戒アラート・暑さ指数](https://www.jma.go.jp/jma/kishou/know/bosai/heat_alert.html)を確認。外部の図解は取り込んでいない |

既存の図鑑達成率は、辞書の母数が173から301になるため変わる。語が追加されても過去の保存字幕を読み直して登場を判定する。今回の画像素材追加はなく、実マイク認識の聞き取り精度はこの登録作業の検証対象外。

[同音異義語の検討記録](../../homonym_handling.md)。今回の除外規則は文字列の誤反応対策であり、音声認識の同音誤変換を文脈から直す機能ではない。
