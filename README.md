# テロッパー / Telopper

その会話、番組になる。日本語の会話を端末内で字幕にし、登録語の辞書解説をテレビ番組風に表示するiPhone専用の試作です。対応OSはiOS 17以降です。

## 実装した範囲

- ホームから雰囲気を選ばず収録開始。参加者全員への同意画面、収録中バッジ
- 日本語の端末内音声認識。音声保存・外部送信なし。非対応端末では収録を開始しない
- 369語の端末内辞書から即時解説。最大2枚、8秒表示、同じ語の再表示抑制、1回60枚上限
- 字幕とテロップの時系列履歴、端末内保存、会話ごとの削除
- 中断時も終了時点の字幕を自動保存。保存失敗時の再試行と、未保存のまま戻る際の確認
- 収録中にホームや別のアプリに切り替えても続行。アプリを終了した場合は、次回起動時に保存された途中経過から結果発表を開く
- ことば図鑑：会話で使った登録語のチェック、コンプリート率、単語から登場した会話へ移動
- カメラなしのポップな収録画面。テロップの出現時に短いアニメーション
- チャレンジモード：未登場の語を1語ずつ出し、使うと解説と次のお題へ。3語ごとに続行を選び、合わない語はパス。1収録最大15語
- 同じことばの解説は1収録につき1回。次の収録では再表示が標準。開始前に登場済みの語を除外できる
- 収録画面のつまみで実際の画面の明るさを調整。終了・背景移行で元へ戻す
- ことばの特徴8軸と時代の手がかりを円形に並ぶ9本のバーで示し、出てきたことばに応じた会話タイトルを終了後に表示。会話図鑑には出会った総括だけが並び、タップするとその会話の履歴を開ける
- 終了時は会話のかたち→会話タイトル→テロップ枚数・新規語数→語彙力ゲージの順に結果発表。保存した新規語の分だけゲージが伸びる
- 「設定と使い方」でテロップの振動をオンにできる（初期設定オフ）。効果音なし
- 分野・表現・年代の図鑑フィルターと、開発者への単語・解説提案（GitHubの公開投稿・要アカウント）
- 前回の会話、登録語の登場回数TOP10（登場した順位のみ表示）、図鑑の達成率に応じた語彙力スタンプ
- 収録前・収録中のオプション。残り時間の表示切り替えと振動設定。1回の実収録は最大10分

生成AI、動画書き出し、話者識別、英語、課金はまだ実装していません。解説は「辞書解説」と表示します。他アプリの通話音声を取り込む機能もありません。

図鑑の対象は登録済み369語です。保存字幕に現れた表記を判定するため、同じ語の言い換えは1語、同じ会話の重複は1件として数えます。履歴を削除すると図鑑の使用状況も更新されます。過去の会話も読み直せます。

## 実際の画面

iPhone 17eの縦向きシミュレータ画像です（2026-12-03）。

[結果発表・語彙力ゲージ](docs/previews/2026-12-03-results/14-recording-results.png) · [9軸レーダー・時代の総括](docs/previews/2026-12-03-results/13-period-recap.png) · [会話図鑑](docs/previews/2026-12-03-results/12-conversation-scenes.png)

以下はチャレンジ追加時点の画面です。

[チャレンジ](docs/previews/2026-12-03-challenge/11-challenge.png) · [ことば提案](docs/previews/2026-12-03-challenge/10-word-suggestion.png) · [会話タイトル](docs/previews/2026-12-03-challenge/07-session-detail.png) · [ホーム](docs/previews/2026-12-03-challenge/01-home.png) · [同意画面](docs/previews/2026-12-03-challenge/02-consent.png) · [テロップ表示のデモ](docs/previews/2026-12-03-challenge/03-demo.png) · [データありのホーム](docs/previews/2026-12-03-challenge/08-home-data.png) · [収録オプション](docs/previews/2026-12-03-challenge/09-recording-options.png) · [図鑑](docs/previews/2026-12-03-challenge/04-encyclopedia.png) · [語の詳細](docs/previews/2026-12-03-challenge/05-word-detail.png)

デモはサンプルの文章を使用しています。実音声の認識精度は別途確認が必要です。[撮影条件と確認範囲](docs/previews/README.md)

## Mac / Xcodeで開く

Xcode 26以上、iOS 17以上。日本語の端末内音声認識に対応する実機で収録を確認してください。シミュレータの開発用画面確認では `-SCREENSHOT_MODE -TELOPPER_DEMO` を起動引数に指定できます。通常画面にデモへの導線はありません。

```sh
git clone https://github.com/Ben-Kei-create/telopper.git
cd telopper
./scripts/install_hooks.sh
open Telopper.xcodeproj
```

scheme `Telopper` を選びます。実機で動かすときはSigning & CapabilitiesのTeamとBundle Identifierを自分のものに変更してください（現在は仮の `com.example.telopper`）。別途Xcodeでフォルダやプロジェクトを新規作成する必要はありません。

既存プロジェクトへ後から取り込む場合は [Xcode取り込み手順](docs/xcode_integration.md) を参照してください。設計の正本は [docs/design_brief.md](docs/design_brief.md) です。

## 構成

```text
App/                     SwiftUI画面・音声認識・収録制御・フォント
Sources/TelopperCore/     モデル・辞書・テロップ制御・JSON保存
Tests/TelopperCoreTests/  共通処理のテスト
Telopper.xcodeproj/       そのまま開けるiOSプロジェクト
docs/                    仕様・調査・確認結果・引き継ぎ
```

## 確認

```sh
swift test
python3 scripts/validate_project.py
xcodebuild -project Telopper.xcodeproj -scheme Telopper \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

GitHub Actionsでは共通テスト89件、iOSシミュレータ向けビルド、画面取得、収録制御・ホーム集計の回帰テスト17件を実行します。MacのXcodeでscheme `Telopper` を選び、Product → Testでも収録制御のテストを実行できます。収録制御のテストは模擬音声サービスを使います。実機マイクと認識の遅延は未確認です。検証の区別と実機チェックリストは [docs/verification.md](docs/verification.md) に記録しています。

開発規約は `dev_format` の `4feffccbcbd6cbace0a12c0e585b0ccf636b9512` をApple / SwiftUI向けに導入しました。取り込んだ規約の雛形にある将来の機能・公開作業は、このアプリの実装済み機能を示すものではありません。

ホームのランキングは、このiPhoneに保存した会話全体の字幕での登場回数です。話者を識別しないため個人別の発話回数ではありません。スタンプは図鑑の達成率に基づく仮デザインで、正式な絵柄は後日作成します。削除した会話は集計から外れます。外部辞書の調査は [日本語の語句データ調査](docs/dictionary_research.md) に記録しています。

辞書は369語です。日常会話・お出かけ・食事・段取り・鑑賞・振り返りに出やすい語に加え、「黒板」「黒板消し」など場面を示す語も収録しています。辞書の母数が増えるため、既存ユーザーのことば図鑑の達成率は変わる場合があります。[編集・提案方針](docs/dictionary_editorial_policy.md)に掲載対象と審査手順を記録しています。提案はユーザー自身がGitHubで公開投稿を確定し、辞書へ自動登録されません。

[収録モード・チャレンジ・会話タイトルの仕様](docs/recording_modes.md)。チャレンジの未登場語は、現在の公開済み辞書から選びます。

[Gemini・Claudeに渡す辞書作成フォーマット](docs/dictionary_handoff/README.md)：担当分け、共通JSON、369語の除外一覧、相互レビュー依頼文をまとめています。

クリア時は短い紙吹雪と成功の振動を表示します。「クリア・結果発表で振動」は設定で変更できます（初期オフ）。[保存後のクリア画面](docs/previews/2026-12-03-celebration/result-celebration.png)。

2026-12-06：[体験改善後の画面と確認結果](docs/previews/2026-12-06-experience/README.md)。初回ホームは字幕・テロップ見本、結果は会話名と決め手2語を先頭に表示します。未検証の語彙入稿は[候補として保持](docs/dictionary_batches/pending_batches.md)し、会話中の出題と集計は確認済み369語です。
