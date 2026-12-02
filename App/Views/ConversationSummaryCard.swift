import SwiftUI
import TelopperCore

struct ConversationSummaryCard: View {
    let session: RecordingSession

    var body: some View {
        if let summary = ConversationSummary.make(for: session) {
            TVPanel {
                VStack(alignment: .leading, spacing: 14) {
                    Label("この会話をひとことで", systemImage: "sparkles")
                        .font(TVTheme.font(12).weight(.bold))
                    Text(summary.title)
                        .font(TVTheme.displayFont(25, relativeTo: .title2))
                        .foregroundStyle(TVTheme.pink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(summary.words.map { "「\($0)」" }.joined(separator: "・"))
                        .font(TVTheme.font(13))
                    Text("字幕のことばからつけた、遊びのタイトルです。")
                        .font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
