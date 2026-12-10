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

2026-12-09: オーナーが影なしガラスの唇を正式アイコンとして採用し、指定の参照画像から測った #F5EBFF を背景の基準色にするよう指示。内蔵 image_gen で背景のみを編集し、sipsで1024×1024のRGB PNGへリサイズ。通常・ダークのAppIconに同じデザインを設定。2026-12-09にOpenAI公式の利用規約（https://openai.com/policies/terms-of-use/ ）の出力帰属条項を再確認。原寸・プロンプトは `designs/2026-12-09-lips-icon/`。ほかのアート・画面・ローカル署名設定は変更しない。

2026-12-09: 起動演出は `App/Views/LaunchAnimationView.swift` のSwiftUIによる独自の文字・図形描画。既存のNoto Sans JP Blackを使用し、新しい外部画像・音声・フォントは追加していない。画像生成の依頼は不要（図形と文字の位置を正確にコマ送りする方が適切）。起動専用の配置と動きで、アイコン・他画面の演出を流用しない。撮影したPNG・動画は検証資料で、アプリのリソースには含めない。

2026-12-09: ホームの背景の泡は既存パレットのSwiftUI図形を時間で移動する。人物タイプと語彙力には既存のイラストを使用。新しい外部素材・音声は追加しない。検証用のスクリーンショットと動画は `previews/2026-12-09-home/`。

2026-12-09: ホームの `HomeWordmark.imageset/home-wordmark-v1.png` は内蔵image_genで作成した透過ロゴ。紫の太字「テロッパー」と黄色の※。以前同日確認済みのOpenAI利用規約の出力帰属条件を適用。生成画像をそのままプロジェクトにコピーし、元ファイルは保持。生成指示は `docs/home_wordmark_prompt.md`。

2026-12-09: オーナーの指定でホームロゴの※を削除。内蔵image_genでv1を編集しv2を追加。透過画像を維持。既存のv1は素材履歴として保持。生成指示はhome_wordmark_prompt.md。

2026-12-10: ホームの水中風浮遊はHomeWaterMotion.swiftのCore MotionとSwiftUIによる変位。新規画像・音声・フォントなし。画像生成は不要（既存カードの位置変化のみ）。

2026-12-10: チュートリアルは既存の文字・パネル・記号を使用し、新規画像なし。振動はCore Hapticsの独自イベント列で、外部素材や他アプリのパターンを複製しない。公式APIを確認: https://developer.apple.com/documentation/corehaptics/chhapticengine 、https://developer.apple.com/documentation/corehaptics/chhapticengine/init(audiosession:) 。画像生成は不要（既存UIと触覚イベントのみ）。

2026-12-10: ユーザーの明示依頼で、承認済みの通常アイコンを内蔵image_genで編集。反転を意識した暗紫の背景・ミント色のガラス唇・白い二本の八重歯・片側を上げた笑み。影なし。通常版は維持し、AppIconのdark appearance用 `app_icon_dark.png` を差し替え。1024px、不透明PNG。第三者画像は追加せず、既存の生成素材の編集として扱う。元画像の利用条件は同日までの通常アイコンの記録を引き継ぐ。原本・実行したプロンプトは `designs/2026-12-10-dark-vampire-icon/`。iPhoneシミュレータ向けビルド成功。
