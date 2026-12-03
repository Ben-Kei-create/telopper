import SwiftUI
import TelopperCore

struct HistoryView: View {
    @EnvironmentObject private var history: HistoryStore
    @State private var deleting: RecordingSession?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("あの会話を、もう一度。")
                    .font(TVTheme.font(24, relativeTo: .title2).weight(.bold))
                Text("字幕・テロップ・会話の総括を見返せます。")
                    .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                NavigationLink { WordEncyclopediaView() } label: {
                    Label("ことば図鑑を見る", systemImage: "book.closed.fill")
                        .font(TVTheme.displayFont(14, relativeTo: .headline))
                }
                NavigationLink { ConversationSceneEncyclopediaView() } label: {
                    Label("会話図鑑を見る", systemImage: "sparkles")
                        .font(TVTheme.displayFont(14, relativeTo: .headline))
                }
                if history.ignoredFileCount > 0 {
                    Text("読み込めない履歴が\(history.ignoredFileCount)件あります。他の履歴は表示できます。")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.pink)
                }
                if let error = history.errorMessage {
                    Text(error).font(TVTheme.font(13)).foregroundStyle(TVTheme.pink)
                    Button("もう一度読み込む") { history.reload() }
                }
                if history.sessions.isEmpty {
                    TVPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            Image(systemName: "text.bubble").font(.largeTitle).foregroundStyle(TVTheme.ink)
                            Text("まだ収録がありません")
                                .font(TVTheme.font(18, relativeTo: .headline).weight(.bold))
                            Text("ホームで番組の雰囲気を選び、会話を始めてみましょう。")
                                .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                        }
                    }
                }
                ForEach(history.sessions) { session in
                    TVPanel {
                        VStack(alignment: .leading, spacing: 16) {
                            NavigationLink { SessionDetailView(session: session) } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                                        Spacer()
                                        Image(systemName: "chevron.right").foregroundStyle(TVTheme.ink)
                                    }
                                    Text(session.title).font(TVTheme.font(18, relativeTo: .headline).weight(.bold)).lineLimit(2)
                                    Text("\(session.style.title) · \(TVTheme.duration(session.duration)) · \(session.telops.count)枚")
                                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Button(role: .destructive) { deleting = session } label: {
                                Label("この履歴を削除", systemImage: "trash")
                                    .font(TVTheme.font(12))
                            }
                        }
                    }
                }
            }
            .padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .navigationTitle("収録の履歴")
        .navigationBarTitleDisplayMode(.inline)
        .alert("この履歴を削除しますか？", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            Button("削除", role: .destructive) {
                if let session = deleting { history.delete(session) }
                deleting = nil
            }
            Button("キャンセル", role: .cancel) { deleting = nil }
        } message: {
            Text("字幕とテロップを削除し、図鑑の使用状況も更新します。この操作は取り消せません。")
        }
        .onAppear { history.reload() }
    }
}

struct SessionDetailView: View {
    let session: RecordingSession

    private var timeline: [TimelineEntry] {
        let captions = session.segments.map { TimelineEntry(id: $0.id, time: $0.startTime, caption: $0.text, telop: nil) }
        let telops = session.telops.map { TimelineEntry(id: $0.id, time: $0.startTime, caption: nil, telop: $0) }
        return (captions + telops).sorted { $0.time < $1.time }
    }

    var body: some View {
        let words = WordEncyclopedia.usedTerms(in: session)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(session.startedAt.formatted(date: .long, time: .shortened))
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                Text(session.title).font(TVTheme.font(26, relativeTo: .title).weight(.bold))
                Text("\(session.style.title) / \(TVTheme.duration(session.duration)) / テロップ\(session.telops.count)枚")
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.accent(for: session.style))
                ConversationSummaryCard(session: session)
                TVPanel {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("この会話のことば")
                                .font(TVTheme.displayFont(17, relativeTo: .headline))
                            Spacer()
                            Text("\(words.count)語")
                                .font(TVTheme.number(18, relativeTo: .headline).weight(.bold))
                        }
                        if words.isEmpty {
                            Text("登録語は見つかりませんでした。")
                                .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), alignment: .leading)], alignment: .leading, spacing: 10) {
                                ForEach(words) { term in
                                    NavigationLink { WordDetailView(term: term) } label: {
                                        Label(term.term, systemImage: "checkmark.circle.fill")
                                            .font(TVTheme.font(12).weight(.bold))
                                            .padding(.horizontal, 10).padding(.vertical, 8)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(TVTheme.lime, in: RoundedRectangle(cornerRadius: 10))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(term.term)、この会話で使用。詳細を開く")
                                }
                            }
                        }
                        NavigationLink { WordEncyclopediaView(session: session) } label: {
                            Label("この会話を図鑑で見る", systemImage: "book.closed")
                                .font(TVTheme.font(13).weight(.bold))
                        }
                    }
                }
                if timeline.isEmpty {
                    Text("字幕は記録されませんでした。")
                        .font(TVTheme.font(15)).foregroundStyle(TVTheme.secondary)
                }
                ForEach(timeline) { entry in
                    HStack(alignment: .top, spacing: 14) {
                        Text(TVTheme.duration(entry.time))
                            .font(TVTheme.number(11, relativeTo: .caption))
                            .foregroundStyle(TVTheme.secondary)
                            .frame(width: 42, alignment: .leading)
                            .padding(.top, 4)
                        if let telop = entry.telop {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(telop.term).font(TVTheme.font(20, relativeTo: .headline).weight(.bold))
                                    .foregroundStyle(TVTheme.accent(for: session.style))
                                Text("※ \(telop.explanation)").font(TVTheme.font(14))
                                Text(telop.origin == .dictionary ? "辞書解説" : "AI解説")
                                    .font(TVTheme.font(10, relativeTo: .caption2)).foregroundStyle(TVTheme.secondary)
                            }
                            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                            .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 12))
                        } else {
                            Text(entry.caption ?? "")
                                .font(TVTheme.font(15)).textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                Text("音声は保存していません。字幕は音声認識の結果で、聞き間違いを含むことがあります。")
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                    .padding(.top, 16)
            }
            .padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .foregroundStyle(TVTheme.ink)
        .navigationTitle("字幕とテロップ")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct TimelineEntry: Identifiable {
    let id: UUID
    let time: TimeInterval
    let caption: String?
    let telop: TelopEvent?
}
