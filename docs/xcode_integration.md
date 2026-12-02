# Xcodeへの取り込み

## まだプロジェクトを作っていない場合（今回の推奨）

1. このリポジトリをMacへcloneする。
2. ルートで `./scripts/install_hooks.sh` を実行する。Gitのhookはcloneされない。
3. `Telopper.xcodeproj` をXcode 26以上で開く。`Package.swift` だけを開くと共通処理しか表示されない。
4. scheme `Telopper` と実行先を選ぶ。マイクを使わない確認はシミュレータの「まずはデモを見る」から。
5. 実機の場合はtargetのSigning & CapabilitiesでTeamとBundle Identifierを設定する。署名情報や鍵はリポジトリへ置かない。
6. 収録開始前に同意画面を全員に見せ、マイクと音声認識を許可する。対応しない端末でサーバー認識に切り替えることはない。

## 後から別のXcodeプロジェクトへ統合する場合

1. 統合先をcommitしておく。既存ファイルの上書きではなく、別branchで差分を確認する。
2. iOS 17以上のSwiftUI App targetへ `App/` のSwiftファイルを追加する。`@main` は `TelopperApp` と既存Appのどちらか1つにする。既存Appを残すなら `HomeView().environmentObject(HistoryStore())` 相当を、Appが所有する `@StateObject` を使って組み込む。
3. ローカルPackageとしてこのリポジトリのルートを追加し、product `TelopperCore` をApp targetへリンクする。`Sources/` のファイルをApp targetへ二重登録しない。
4. `App/Resources/` のフォント・ライセンス、`App/Assets.xcassets` のカラーをresourceへ追加する。Copy Bundle Resourcesへの重複登録を避ける。
5. `App/Info.plist` の `NSMicrophoneUsageDescription`、`NSSpeechRecognitionUsageDescription`、`UIAppFonts`、起動画面の色を統合する。既存Info.plist全体を置き換えない。フォントはBundle直下の `NotoSansJP.ttf`、`NotoSansJPBlack.ttf`、`Inter.ttf` として登録する。
6. `docs/verification.md` の実機確認を行う。テロップの追加は `Glossary.swift` とテストを同時に更新する。

履歴はApplication Support配下の `Telopper/Sessions/<UUID>.json`。字幕の内容や表示文言をIDにしていない。アプリを作り直してBundle Identifierを変えると、既存アプリとは別の保存領域になる。

## 開発上の注意

- 現在のAppアイコンは未設定。生成依頼の案は `docs/icon_prompts.md`。起動演出も最終仕上げ段階の作業。
- 生成AIの型 `ExplanationOrigin.onDeviceAI` と解説置換APIは拡張用。今のAppから生成AIを呼ぶ処理はない。
- 実機で45秒ごとの認識タスク更新を確認する。更新時に短い音声の取りこぼしが起こり得るため、遅延目標2秒以内を達成したとは扱わない。
- 端末を離れる・画面をロックする・通話で割り込まれると収録を終了する。自動再開しない。

## ことば図鑑

`WordEncyclopedia` は保存済みRecordingSessionから使用語を算出します。保存JSONの形は変えていないため、既存履歴をそのまま読めます。使用語は字幕のセグメントごとに判定し、テロップ表示枚数の制限とは独立です。字幕内容のない古い履歴のみ、保存テロップの登録語から判定します。

スクリーンショットの図鑑画面はDEBUG限定のサンプル履歴をメモリ内で使います。実利用の図鑑にはデモやサンプルを追加しません。
