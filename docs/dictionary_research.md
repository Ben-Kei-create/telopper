# 日本語の語句データ調査

確認日：2026-12-03。目的は、日本語の会話からことばを登録し、日本語の短い解説・図鑑・ランキングに使えるデータを選ぶこと。調査のみで、以下の外部データはまだアプリへ取り込んでいない。

第一候補は **日本語WordNet＋本アプリ独自の会話語・流行語**。単語を見つける処理と、日本語の意味を提供するデータは分ける。以下の評価は各公開仕様に基づく実装上の判断であり、アプリへの組み込み速度・認識精度は未計測。

| 候補 | 提供するもの | 今回の評価 | 条件・公式出典 |
|---|---|---|---|
| [bond-lab/wnja](https://github.com/bond-lab/wnja) | 日本語の語彙・語義・同義語。v2.1のREADMEは90,706 lexical entries、日本語定義67,064件を記載。これらは重複のない「図鑑の見出し語数」と同一ではない | 日本語の意味データの第一候補。複数語義の扱い・自然な短文化・日常会話での適合性を確かめる。全件を自動テロップ対象にせず、表示対象を選別する | [README](https://github.com/bond-lab/wnja/blob/master/README.md)、[ライセンス本体](https://github.com/bond-lab/wnja/blob/master/docs/license.txt)。利用・複製・改変・配布を目的を問わず無償で認め、著作権表示・条件・免責の保持等を要求する |
| [WorksApplications/SudachiDict](https://github.com/WorksApplications/SudachiDict) | 形態素解析器Sudachiの語彙。small/core/fullがあり、fullには様々な固有名詞も含む | 表記正規化・語の区切りの候補。日本語の説明文を出す国語辞書の代替にはしない。iPhone上の解析器・容量・処理時間を別途評価する | [README](https://github.com/WorksApplications/SudachiDict/blob/develop/README.md)はApache 2.0。[LEGAL](https://github.com/WorksApplications/SudachiDict/blob/develop/LEGAL)にはUniDic・NEologd等の通知があるため、採用版の同梱条件を確認する |
| [scriptin/jmdict-simplified](https://github.com/scriptin/jmdict-simplified) | JMdict等を扱いやすいJSONへ変換。common-only版もある | 読み・表記・多言語訳の補助候補。日本語から日本語の一言解説をそのまま得られる主データとは扱わない | [README](https://github.com/scriptin/jmdict-simplified/blob/master/README.md)、[EDRDGの条件](https://www.edrdg.org/edrdg/licence.html)。辞書由来データはCC BY-SA 4.0。出典表示・派生データの継承・更新手順等を確認。コードやNPMパッケージとデータのライセンスを混同しない |
| [tatuylonen/wiktextract](https://github.com/tatuylonen/wiktextract) | Wiktionaryダンプから語義・品詞等をJSONLへ抽出するツール | 将来の不足語補完候補。抽出元の版と言語・語義品質を確認する。ツールを入れただけで日本語の意味が全語に揃うわけではない | [README](https://github.com/tatuylonen/wiktextract/blob/master/README.md)、[LICENSE](https://github.com/tatuylonen/wiktextract/blob/master/LICENSE)。ツール本体はMIT、辞書本文は抽出元の別ライセンス。採用するデータ版の条件は今回未確定 |

## iPhone内蔵機能との役割分担

[NLTokenizer](https://developer.apple.com/documentation/naturallanguage/nltokenizer) / [NLTagger](https://developer.apple.com/documentation/naturallanguage/nltagger)は、文を単語へ分けたり品詞・原形などを扱う候補。収録中の負荷と日本語の区切り・活用語・複合語を実機で確かめる。単語抽出ができても、それだけで日本語の意味データが得られるわけではない。

[UIReferenceLibraryViewController](https://developer.apple.com/documentation/uikit/uireferencelibraryviewcontroller)は単語の標準辞書画面を開く用途。語句一覧の表示や辞書内容の再出版に使用しないよう明記されており、内蔵辞書の全件取り出し元にはしない。

## 次に取り込む場合の具体的な手順

1. WordNetのリリースを固定し、ハッシュ・ライセンス・件数を保存する。外部データ用の出典・語義ID・辞書版を、アプリ独自の46語とは別に保持する。
2. 会話に向く一般語を候補にし、人名や同形異義語・不要な専門語・不自然な長文を点検する。語義を決められないときに誤った短い断定を出さない。
3. 収録中に全辞書を毎回総当たりしない。語句抽出と索引検索を分け、語彙数増加後の容量・速度・読み込みを測る。
4. 説明文・表記・読み・品詞・別名・語義IDを扱える取り込み形式にする。現在の15〜30文字の独自解説と外部の長い定義を無条件に同一視しない。
5. 辞書を拡張すると図鑑の母数が変わる。達成率・スタンプが変わることを版ごとに説明し、旧履歴との一致・ランキング・削除連動を再検証する。
6. 古い字幕の言い直しや途中仮説を二重に登録せず、保存済みの確定した記録を集計元にする。デモ・画面確認用データは実績へ混ぜない。

## 今回の実装との境界

ホームのTOP10は既存の登録46語について保存字幕内の登場回数を数える。別名の重なりは1回として扱い、同数は正規語順で固定する。人物ごとの話者識別はしない。外部辞書からの大量登録・未知語の自動登録はまだ実装していない。
