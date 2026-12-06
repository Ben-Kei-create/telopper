# 素材とライセンス

確認日: 2026-12-02。外部画像・BGM・効果音は未使用。辞書の短文は本アプリ用に記述し、他辞書本文は転載していない。

| 素材 | 公式の出典 | 利用条件・確認 | 組み込み |
|---|---|---|---|
| Noto Sans JP 可変フォント | https://github.com/google/fonts/tree/main/ofl/notosansjp | 公式配布のOFL.txtを取得。SIL OFL1.1は商用利用・アプリ埋め込み・再配布可、ライセンスを同梱。fontToolsで本文用wght=400・見出し用wght=900を静的インスタンス化（字形追加・削除なし） | App/Resources/Fonts/NotoSansJP.ttf・NotoSansJPBlack.ttf とLicenses/NotoSansJP-OFL.txt。UIAppFonts登録、Dynamic Type対応、設定内全文表示 |
| Inter 可変フォント | https://github.com/google/fonts/tree/main/ofl/inter | 公式配布のOFL.txtを取得。同じくSIL OFL1.1、変更なし | App/Resources/Fonts/Inter.ttf とLicenses/Inter-OFL.txt。数値表示に使用 |
| SF Symbols | https://developer.apple.com/sf-symbols/ | OS標準のsystemImageをアプリUIで使用。シンボルデータの再配布なし | SwiftUI Image/Label |
| 配色・カード・テロップ装飾 | 本アプリ独自のSwiftUI描画 | 他番組のロゴ・レイアウト・映像は使用しない | App/Views/TVTheme.swift、StudioView.swift |
| アイコン・語彙力スタンプ・図鑑の表紙と空状態・結果の飾り | 2026-12-06のオーナー依頼で本アプリ用に生成。[OpenAI利用規約](https://openai.com/policies/terms-of-use/) | 2026-12-06に出力の帰属条項を確認。外部素材集や既存の番組ロゴは使用していない。最高位スタンプは独自の紋章 | App/Assets.xcassets。通常・ダークのアイコンと透過素材14点 |
| ことばの解説のタグ絵 | 2026-12-06のオーナー依頼で本アプリ用に生成。[OpenAI利用規約](https://openai.com/policies/terms-of-use/) | 2026-12-06に出力の帰属条項を確認。顕微鏡・砂時計などを独自の配色と輪郭で制作 | App/Assets.xcassets。会話の特徴8点・時代1点・場面1点の透過PNG |

アプリアイコンの仕様と素材名は `visual_asset_brief.md` を参照。フォント失敗時はOSのfallbackとなるが、Macで両フォントのPostScript名と収録語の表示を最終確認する。

2026-12-02: オーナーが選んだカメラOFFのポップ案（Canvaの参考 https://www.canva.com/M/MAHckWoZJhM ）を、SwiftUIの色・線・角丸・影で実装。生成画像そのものや人物画像はアプリに組み込んでいない。

2026-12-03: ホームのタイトルを当初のNoto Sans JP Blackへ戻し、Dela Gothic Oneのフォント・ライセンスの同梱を取りやめた。語彙力スタンプはOS標準シンボルによる仮表示で、正式な絵柄は後日作成する。外部辞書の候補は `dictionary_research.md` に記録し、現時点では未組み込み。

2026-12-06: 語彙の分割追加第1弾。日本語WordNet 2.1（https://bond-lab.github.io/wnja/ 、公式配布 https://github.com/bond-lab/wnja/releases/tag/v2.1 ）の語義・読みを参照し、説明を短文に編集。公式ライセンス https://raw.githubusercontent.com/bond-lab/wnja/master/docs/license.txt を確認し、使用・変更・商用再配布が可能であること、および著作権・条件・免責条項の保持を確認した。全文を `App/Resources/Licenses/JapaneseWordNet-LICENSE.txt` に同梱、設定から表示。個別の参照ID・追加の一次資料は `dictionary_batches/2026-12-06-reviewed-life-001/source-evidence.json`。WordNet全体やWikidata取得候補をそのままアプリに転載していない。wordfreqは候補調査のみに使用し、頻度データ・ランキング・数値を製品に同梱していない。Wikidata取得はサービス制限のため中止し、製品データには使っていない。
