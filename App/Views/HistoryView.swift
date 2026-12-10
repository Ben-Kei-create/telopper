import SwiftUI
import TelopperCore

struct HistoryView: View {
    @EnvironmentObject private var history: HistoryStore
    @State private var search = ""
    @State private var month: Date?
    @State private var pageIndex = 0
    @State private var selecting = false
    @State private var selection: Set<UUID> = []
    @State private var deletingIDs: Set<UUID> = []
    @State private var confirmingDelete = false
    @State private var toast: TVToast?

    private var months: [Date] {
        Array(Set(history.sessions.compactMap { Calendar.current.dateInterval(of: .month, for: $0.startedAt)?.start })).sorted(by: >)
    }
    private var filtered: [RecordingSession] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return history.sessions.filter { session in
            let inMonth = month == nil || Calendar.current.dateInterval(of: .month, for: session.startedAt)?.start == month
            let texts = [session.title, session.conversationScene ?? ""] + session.segments.map(\.text) + session.telops.map(\.term)
            return inMonth && (query.isEmpty || texts.contains { $0.localizedStandardContains(query) })
        }
    }

    var body: some View {
        let sessions = filtered
        let page = LibraryPage(totalCount: sessions.count, pageSize: 20, index: pageIndex)
        LibraryPagedScrollView(pageIndex: pageIndex) {
            LazyVStack(alignment: .leading, spacing: 18) {
                Text("会話の整理")
                    .font(TVTheme.displayFont(26, relativeTo: .title2))
                Text("保存\(history.sessions.count)件 · 字幕と解説だけを保存")
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                TVSearchField(prompt: "会話名・ことば・字幕を検索", text: $search)
                TVGlassSelect(title: "収録した月", value: month?.formatted(.dateTime.year().month(.wide)) ?? "すべての月", selection: $month) {
                    Text("すべての月").tag(Optional<Date>.none)
                    ForEach(months, id: \.self) { date in
                        Text(date.formatted(.dateTime.year().month(.wide))).tag(Optional(date))
                    }
                }
                if let error = history.errorMessage {
                    Text(error).font(TVTheme.font(13)).foregroundStyle(TVTheme.pink)
                    Button("再読み込み") { history.reload() }
                }
                if history.ignoredFileCount > 0 {
                    Text("読み込めない履歴が\(history.ignoredFileCount)件あります。")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.pink)
                }
                if selecting {
                    HStack {
                        Button("このページを選択") { selection.formUnion(sessions[page.range].map(\.id)) }
                        Spacer()
                        Button("選択を解除") { selection = [] }
                    }.font(TVTheme.font(13)).frame(minHeight: 44)
                }
                if sessions.isEmpty {
                    Text(history.sessions.isEmpty ? "まだ収録がありません。ホームの収録スタートから始められます。" : "条件に合う会話がありません。")
                        .font(TVTheme.font(14))
                }
                ForEach(Array(sessions[page.range])) { session in
                    TVPanel {
                        if selecting {
                            Toggle(isOn: selectionBinding(for: session.id)) {
                                row(session)
                            }
                            .toggleStyle(TVCheckboxStyle())
                        } else {
                            HStack(alignment: .center, spacing: 8) {
                                NavigationLink { SessionDetailView(session: session) } label: { row(session) }
                                    .buttonStyle(CardPressStyle())
                                Menu {
                                    Button(role: .destructive) {
                                        deletingIDs = [session.id]
                                        confirmingDelete = true
                                    } label: {
                                        Label("この履歴を削除", systemImage: "trash")
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .frame(width: 44, height: 44)
                                        .tvGlass(in: Circle(), interactive: true)
                                }
                                .buttonStyle(CardPressStyle())
                                .accessibilityLabel("履歴の操作")
                            }
                        }
                    }
                }
                if page.count > 1 {
                    HStack {
                        Button("前へ") { pageIndex = page.index - 1 }.disabled(page.index == 0)
                        Spacer()
                        Text("\(page.index + 1) / \(page.count)ページ")
                        Spacer()
                        Button("次へ") { pageIndex = page.index + 1 }.disabled(page.index + 1 >= page.count)
                    }.font(TVTheme.font(14)).frame(minHeight: 44)
                }
            }.padding(20).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background).foregroundStyle(TVTheme.ink)
        .navigationTitle("会話の整理").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(selecting ? "完了" : "選択") { selecting.toggle(); if !selecting { selection = [] } }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if selecting {
                Button("選択した\(selection.count)件を削除", role: .destructive) {
                    deletingIDs = selection; confirmingDelete = true
                }
                .font(TVTheme.font(15).weight(.bold)).frame(maxWidth: .infinity, minHeight: 50)
                .disabled(selection.isEmpty).background(TVTheme.panel)
            }
        }
        .alert("\(deletingIDs.count)件の履歴を削除しますか？", isPresented: $confirmingDelete) {
            Button("削除", role: .destructive) { deleteRequestedSessions() }
            Button("キャンセル", role: .cancel) { deletingIDs = [] }
        } message: {
            Text("選んだ会話の字幕と解説が端末から消えます。取り消せません。")
        }
        .tvToast($toast)
        .onAppear { history.reload() }
        .onChange(of: search) { _, _ in pageIndex = 0 }
        .onChange(of: month) { _, _ in pageIndex = 0 }
        .onChange(of: history.sessions.map(\.id)) { _, ids in
            selection.formIntersection(ids)
            if let month, !months.contains(month) { self.month = nil }
        }
    }

    private func selectionBinding(for id: UUID) -> Binding<Bool> {
        Binding {
            selection.contains(id)
        } set: { checked in
            if checked { selection.insert(id) } else { selection.remove(id) }
        }
    }

    private func deleteRequestedSessions() {
        let removed = history.delete(ids: deletingIDs)
        selection.subtract(removed)
        if !removed.isEmpty, removed == deletingIDs {
            toast = TVToast(message: "履歴を\(removed.count)件削除しました")
        }
        deletingIDs = []
    }

    private func row(_ session: RecordingSession) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
            Text(session.conversationScene.map { $0 + "みたいな会話" } ?? session.title)
                .font(TVTheme.font(17).weight(.bold)).lineLimit(2)
            if session.conversationScene != nil {
                Text(session.title).font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary).lineLimit(2)
            }
            Text("\(TVTheme.duration(session.duration)) · テロップ\(session.telops.count)枚")
                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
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
                                    NavigationLink { WordUsageContextView(term: term, session: session) } label: {
                                        Label(term.term, systemImage: "checkmark.circle.fill")
                                            .font(TVTheme.font(12).weight(.bold))
                                            .padding(.horizontal, 10).padding(.vertical, 8)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(TVTheme.lime, in: RoundedRectangle(cornerRadius: 10))
                                    }
                                    .buttonStyle(CardPressStyle())
                                    .accessibilityLabel("\(term.term)、この会話で使用。前後の字幕を開く")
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
