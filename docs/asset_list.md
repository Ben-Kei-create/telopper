# 素材とライセンス

確認日: 2026-12-02。外部画像・BGM・効果音は未使用。辞書の短文は本アプリ用に記述し、他辞書本文は転載していない。

| 素材 | 公式の出典 | 利用条件・確認 | 組み込み |
|---|---|---|---|
| Dela Gothic One | https://github.com/google/fonts/tree/main/ofl/delagothicone | 2026-12-03に公式OFL.txtを確認。SIL OFL1.1により商用利用・アプリ埋め込み・ライセンス付き再配布可。変更なし | DelaGothicOne-Regular.ttf と DelaGothicOne-OFL.txt。ホームのロゴ文字専用、UIAppFonts登録、Dynamic Type対応、設定内全文表示 |
| Noto Sans JP 可変フォント | https://github.com/google/fonts/tree/main/ofl/notosansjp | 公式配布のOFL.txtを取得。SIL OFL1.1は商用利用・アプリ埋め込み・再配布可、ライセンスを同梱。fontToolsで本文用wght=400・見出し用wght=900を静的インスタンス化（字形追加・削除なし） | App/Resources/Fonts/NotoSansJP.ttf・NotoSansJPBlack.ttf とLicenses/NotoSansJP-OFL.txt。UIAppFonts登録、Dynamic Type対応、設定内全文表示 |
| Inter 可変フォント | https://github.com/google/fonts/tree/main/ofl/inter | 公式配布のOFL.txtを取得。同じくSIL OFL1.1、変更なし | App/Resources/Fonts/Inter.ttf とLicenses/Inter-OFL.txt。数値表示に使用 |
| SF Symbols | https://developer.apple.com/sf-symbols/ | OS標準のsystemImageをアプリUIで使用。シンボルデータの再配布なし | SwiftUI Image/Label |
| 配色・カード・テロップ装飾 | 本アプリ独自のSwiftUI描画 | 他番組のロゴ・レイアウト・映像は使用しない | App/Views/TVTheme.swift、StudioView.swift |

Appアイコンは未作成。生成プロンプトはdocs/icon_prompts.md。フォント失敗時はOSのfallbackとなるが、Macで両フォントのPostScript名と収録語の表示を最終確認する。

2026-12-02: オーナーが選んだカメラOFFのポップ案（Canvaの参考 https://www.canva.com/M/MAHckWoZJhM ）を、SwiftUIの色・線・角丸・影で実装。生成画像そのものや人物画像はアプリに組み込んでいない。
