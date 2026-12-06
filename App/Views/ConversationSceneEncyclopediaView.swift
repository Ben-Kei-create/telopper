import SwiftUI
import TelopperCore

struct ConversationSceneEncyclopediaView: View {
    @EnvironmentObject private var history: HistoryStore

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if history.errorMessage != nil || history.ignoredFileCount > 0 {
                    TVPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("一部の履歴を確認できません", systemImage: "exclamationmark.triangle")
                                .font(TVTheme.font(14).weight(.bold))
                            Text(history.errorMessage ?? "読み込めない履歴が\(history.ignoredFileCount)件あります。会話図鑑は読み込めた履歴から表示しています。")
                                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                            Button("履歴を再読み込み") { history.reload() }
                                .font(TVTheme.font(13).weight(.bold))
                        }
                    }
                }
                if history.conversationScenes.isEmpty {
                    TVPanel {
                        if history.errorMessage != nil || history.ignoredFileCount > 0 {
                            Text("表示できる総括はありません。履歴を再読み込みしてください。")
                                .font(TVTheme.font(14))
                        } else {
                            VStack(spacing: 10) {
                                TVIllustration("empty_conversations").frame(width: 180, height: 135)
                                Text("まだ会話名がありません")
                                    .font(TVTheme.font(14).weight(.bold))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                ForEach(history.conversationScenes) { scene in
                    NavigationLink {
                        if scene.sessions.count == 1, let session = scene.sessions.first {
                            SessionDetailView(session: session)
                        } else {
                            ConversationSceneSessionsView(title: scene.title)
                        }
                    } label: {
                        TVPanel {
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("\(scene.title)みたいな会話")
                                        .font(TVTheme.displayFont(17, relativeTo: .headline))
                                    Text("\(scene.sessions.count)件の会話")
                                        .font(TVTheme.font(12))
                                        .foregroundStyle(TVTheme.secondary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(24)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .foregroundStyle(TVTheme.ink)
        .navigationTitle("会話図鑑")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ConversationSceneSessionsView: View {
    let title: String
    @EnvironmentObject private var history: HistoryStore

    var body: some View {
        let sessions = history.conversationScenes.first { $0.title == title }?.sessions ?? []
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Text("\(title)みたいな会話")
                    .font(TVTheme.displayFont(23, relativeTo: .title2))
                    .foregroundStyle(TVTheme.pink)
                if sessions.isEmpty {
                    Text("この総括の会話履歴はありません。")
                        .font(TVTheme.font(14))
                }
                ForEach(sessions) { session in
                    NavigationLink {
                        SessionDetailView(session: session)
                    } label: {
                        TVPanel {
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(session.title)
                                        .font(TVTheme.displayFont(16, relativeTo: .headline))
                                    Text("\(session.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(TVTheme.duration(session.duration))")
                                        .font(TVTheme.font(12))
                                        .foregroundStyle(TVTheme.secondary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(24)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .foregroundStyle(TVTheme.ink)
        .navigationTitle("この総括の履歴")
        .navigationBarTitleDisplayMode(.inline)
    }
}
