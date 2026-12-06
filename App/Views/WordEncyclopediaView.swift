import SwiftUI
import TelopperCore

/// A view of the registered glossary, checked automatically against saved captions.
struct WordEncyclopediaView: View {
    var session: RecordingSession? = nil
    var knownTermsAtStart: Set<String>? = nil
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("wordBirthDecade") private var birthDecade = 0
    @AppStorage("wordDefaultBrowseMode") private var defaultMode = WordBrowseMode.generation.rawValue
    @State private var browseMode = WordBrowseMode.kana
    @State private var appliedDefault = false
    @State private var randomSeed = UInt64.random(in: 0...UInt64.max)
    @State private var trendYear: Int?
    @State private var trendDecade: Int?
    @State private var search = ""
    @State private var kana: KanaSection?
    @State private var pageIndex = 0
    @State private var filter: WordUsageFilter = .all
    @State private var category: WordCategory?
    @State private var wordTag: WordTag?
    @State private var era: WordEra?
    @State private var metadataExpanded = false

    init(session: RecordingSession? = nil, knownTermsAtStart: Set<String>? = nil) {
        self.session = session
        self.knownTermsAtStart = knownTermsAtStart
        _filter = State(initialValue: session == nil ? .all : .used)
    }

    private var newWordIDs: Set<String> {
        guard let current = contextualSession else { return [] }
        let known = knownTermsAtStart ?? Set(history.sessions.filter {
            $0.id != current.id && $0.startedAt < current.startedAt
        }.flatMap { WordEncyclopedia.usedTerms(in: $0).map(\.id) })
        return Set(WordEncyclopedia.usedTerms(in: current).map(\.id)).subtracting(known)
    }

    private var globalEncyclopedia: WordEncyclopedia {
        history.encyclopedia
    }

    private var contextualSession: RecordingSession? {
        guard let session else { return nil }
        return history.sessions.first { $0.id == session.id }
    }

    private func displayedEntries(in global: WordEncyclopedia) -> [WordEntry] {
        guard session != nil else { return global.entries }
        let current = contextualSession
        let usedIDs = Set(current.map { WordEncyclopedia.usedTerms(in: $0).map(\.id) } ?? [])
        return global.entries.map { entry in
            WordEntry(term: entry.term, sessions: usedIDs.contains(entry.id) ? current.map { [$0] } ?? [] : [])
        }
    }

    private func filteredEntries(in entries: [WordEntry]) -> [WordEntry] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return entries.filter { entry in
            let matchesUsage = filter == .all || (filter == .used ? entry.isUsed : !entry.isUsed)
            let matchesSearch = query.isEmpty ||
                ([entry.term.term, entry.term.explanation, entry.term.metadata?.reading ?? ""] + entry.term.aliases)
                    .contains { $0.localizedStandardContains(query) }
            let years = VocabularyTimeline.trendYears(in: entry.term)
            return matchesUsage && matchesSearch &&
                (session != nil || browseMode != .unused || !entry.isUsed) &&
                (trendYear == nil || years.contains(trendYear!)) &&
                (trendDecade == nil || years.contains { $0 / 10 * 10 == trendDecade }) &&
                (kana == nil || KanaSection.section(for: entry.term) == kana) &&
                (category == nil || entry.term.category == category) &&
                (wordTag.map { entry.term.tags.contains($0) } ?? true) &&
                (era == nil || entry.term.era == era)
        }
    }

    private var columns: [GridItem] {
        dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible(), spacing: 12)]
            : [GridItem(.adaptive(minimum: 145), spacing: 12)]
    }

    var body: some View {
        let entries = displayedEntries(in: globalEncyclopedia)
        let newIDs = newWordIDs
        let filtered = filteredEntries(in: entries)
        let keys = Dictionary(uniqueKeysWithValues: filtered.map { ($0.id, KanaSection.sortKey(for: $0.term)) })
        let currentYear = Calendar.current.component(.year, from: .now)
        let distances = Dictionary(uniqueKeysWithValues: filtered.map { ($0.id, VocabularyTimeline.generationDistance(for: $0.term, birthDecade: birthDecade, currentYear: currentYear) ?? Int.max) })
        let visibleEntries = filtered.sorted {
            if session != nil && newIDs.contains($0.id) != newIDs.contains($1.id) { return newIDs.contains($0.id) }
            if session == nil {
                if browseMode == .random {
                    let left = VocabularyTimeline.randomKey(for: $0.id, seed: randomSeed)
                    let right = VocabularyTimeline.randomKey(for: $1.id, seed: randomSeed)
                    if left != right { return left < right }
                } else if browseMode == .generation {
                    let left = distances[$0.id] ?? Int.max
                    let right = distances[$1.id] ?? Int.max
                    if left != right { return left < right }
                }
            }
            let left = keys[$0.id] ?? $0.id, right = keys[$1.id] ?? $1.id
            return left == right ? $0.id < $1.id : left < right
        }
        let page = LibraryPage(totalCount: visibleEntries.count, index: pageIndex)
        let usedCount = entries.filter(\.isUsed).count
        LibraryPagedScrollView(pageIndex: pageIndex) {
            VStack(alignment: .leading, spacing: 16) {
                if session != nil { Text("今回のことば").font(TVTheme.displayFont(28, relativeTo: .largeTitle)) }
                if history.ignoredFileCount > 0 || history.errorMessage != nil {
                    TVPanel {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("一部の履歴を確認できません", systemImage: "exclamationmark.triangle")
                                .font(TVTheme.font(14).weight(.bold))
                                .foregroundStyle(TVTheme.pink)
                            Text(history.errorMessage != nil ? "使用状況が最新ではない可能性があります。履歴を再読み込みしてください。" : "読み込めない履歴が\(history.ignoredFileCount)件あります。図鑑は読み込めた会話から集計しています。")
                                .font(TVTheme.font(12))
                                .foregroundStyle(TVTheme.secondary)
                            Button("履歴を再読み込み") { history.reload() }
                                .font(TVTheme.font(13).weight(.bold))
                        }
                    }
                }
                if session == nil { completionCard }
                if let session {
                    contextCard(session, totalCount: entries.count, usedCount: usedCount)
                }
                if session == nil { discoveryControls }
                searchField
                kanaPicker
                DisclosureGroup("流行した年・分野で絞り込む", isExpanded: $metadataExpanded) { metadataFilters }
                    .font(TVTheme.font(12)).tint(TVTheme.ink)
                if session != nil || browseMode != .unused { filterBar(totalCount: entries.count, usedCount: usedCount) }
                HStack {
                    Text(verbatim: trendYear.map { String($0) + "年に流行したことば" } ?? (session == nil ? "登録されていることば" : "この会話での使用状況"))
                        .font(TVTheme.font(14, relativeTo: .headline).weight(.bold))
                    Spacer()
                    Text("\(visibleEntries.count)語")
                        .font(TVTheme.number(13, relativeTo: .caption).weight(.semibold))
                        .foregroundStyle(TVTheme.secondary)
                }
                Color.clear.frame(height: 0).id("library-word-grid")
                if visibleEntries.isEmpty {
                    emptyState
                } else {
                    pageControls(page)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                        ForEach(Array(visibleEntries[page.range])) { entry in
                            NavigationLink { WordDetailView(term: entry.term) } label: {
                                wordCard(entry, isNew: session != nil && newIDs.contains(entry.id))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if page.count > 1 { pageControls(page) }
                Text("対象はこの図鑑に登録した\(globalEncyclopedia.totalCount)語です。字幕に現れたことばを自動で判定し、履歴を削除すると判定も更新されます。音声認識の聞き間違いを含む場合があります。")
                    .font(TVTheme.font(11, relativeTo: .caption))
                    .foregroundStyle(TVTheme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            if !appliedDefault && session == nil {
                appliedDefault = true
                browseMode = WordBrowseMode(rawValue: defaultMode) ?? .kana
                if birthDecade == 0 && browseMode == .generation { browseMode = .kana }
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-SCREENSHOT_MODE") && ProcessInfo.processInfo.arguments.contains("-TELOPPER_TREND_YEAR") {
                    trendYear = 2022
                    metadataExpanded = true
                }
                #endif
            }
        }
        .onChange(of: defaultMode) { _, value in
            if session == nil { browseMode = WordBrowseMode(rawValue: value) ?? .kana }
        }
        .onChange(of: birthDecade) { _, _ in pageIndex = 0 }
        .onChange(of: browseMode) { _, _ in pageIndex = 0; filter = .all }
        .onChange(of: trendYear) { _, _ in pageIndex = 0 }
        .onChange(of: trendDecade) { _, _ in pageIndex = 0; trendYear = nil }
        .onChange(of: search) { _, _ in pageIndex = 0 }
        .onChange(of: kana) { _, _ in pageIndex = 0 }
        .onChange(of: filter) { _, _ in pageIndex = 0 }
        .onChange(of: category) { _, _ in pageIndex = 0 }
        .onChange(of: wordTag) { _, _ in pageIndex = 0 }
        .onChange(of: era) { _, _ in pageIndex = 0 }
        .background(TVTheme.background)
        .foregroundStyle(TVTheme.ink)
        .navigationTitle(session == nil ? "ことば図鑑" : "この会話のことば")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { WordSuggestionView(term: search) } label: {
                    Label("ことばを提案", systemImage: "plus.bubble")
                }
            }
        }
    }

    private var discoveryControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(WordBrowseMode.allCases) { mode in
                        Button(mode.title) { browseMode = mode; defaultMode = mode.rawValue }
                            .font(TVTheme.font(13).weight(.bold))
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(browseMode == mode ? TVTheme.lime : TVTheme.panel, in: Capsule())
                            .accessibilityAddTraits(browseMode == mode ? .isSelected : [])
                    }
                }.buttonStyle(.plain)
            }
            NavigationLink { WordDiscoveryPreferencesView() } label: {
                Label("表示設定", systemImage: "slider.horizontal.3")
                    .font(TVTheme.font(12)).frame(minHeight: 44)
            }
            if browseMode == .generation {
                if birthDecade > 0 {
                    Text("\(birthDecade, format: .number.grouping(.never))年代生まれ · 若い頃に近い年の語を優先")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                } else {
                    NavigationLink("生まれた年代を選ぶ") { WordDiscoveryPreferencesView() }
                        .font(TVTheme.font(13)).frame(minHeight: 44)
                }
            }
            if browseMode == .random {
                Button("並べ直す") { randomSeed = .random(in: 0...UInt64.max); pageIndex = 0 }
                    .font(TVTheme.font(13).weight(.bold)).frame(minHeight: 44)
            }
        }
    }

    private var kanaPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button("すべて") { kana = nil }
                    .padding(10).background(kana == nil ? TVTheme.lime : TVTheme.panel, in: Capsule())
                ForEach(KanaSection.allCases) { row in
                    Button(row.rawValue) { kana = row }
                        .frame(minWidth: 44, minHeight: 44)
                        .background(kana == row ? TVTheme.lime : TVTheme.panel, in: Capsule())
                        .accessibilityLabel(row == .alphanumeric || row == .other ? row.rawValue : row.rawValue + "行")
                        .accessibilityAddTraits(kana == row ? .isSelected : [])
                }
            }
        }
        .font(TVTheme.font(14).weight(.bold)).buttonStyle(.plain)
    }

    private func pageControls(_ page: LibraryPage) -> some View {
        HStack {
            Button { pageIndex = page.index - 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }
                .disabled(page.index == 0).accessibilityLabel("前のページ")
            Spacer()
            Picker("ページ", selection: Binding(get: { page.index }, set: { pageIndex = $0 })) {
                ForEach(0..<page.count, id: \.self) { Text("\($0 + 1) / \(page.count)ページ").tag($0) }
            }
            .pickerStyle(.menu)
            Spacer()
            Button { pageIndex = page.index + 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }
                .disabled(page.index + 1 >= page.count).accessibilityLabel("次のページ")
        }
        .font(TVTheme.font(13).weight(.bold)).tint(TVTheme.ink)
    }

    private var metadataFilters: some View {
        VStack(alignment: .leading, spacing: 8) {
            let years = Array(Set(globalEncyclopedia.entries.flatMap { VocabularyTimeline.trendYears(in: $0.term) })).sorted(by: >)
            Picker("流行した年代", selection: $trendDecade) {
                Text("流行した年代：すべて").tag(Optional<Int>.none)
                ForEach(Array(Set(years.map { $0 / 10 * 10 })).sorted(by: >), id: \.self) { decade in
                    Text("\(decade, format: .number.grouping(.never))年代").tag(Optional(decade))
                }
            }
            Picker("流行した年", selection: $trendYear) {
                Text("流行した年：すべて").tag(Optional<Int>.none)
                ForEach(years.filter { trendDecade == nil || $0 / 10 * 10 == trendDecade }, id: \.self) { year in
                    Text("\(year, format: .number.grouping(.never))年").tag(Optional(year))
                }
            }
            Text("出典で確認できた年だけを掲載。年が変わっても記録は残ります。")
                .font(TVTheme.font(11)).foregroundStyle(TVTheme.secondary)
            Picker("分野", selection: $category) {
                Text("分野：すべて").tag(Optional<WordCategory>.none)
                ForEach(WordCategory.allCases) { Text($0.title).tag(Optional($0)) }
            }
            Picker("表現", selection: $wordTag) {
                Text("表現：すべて").tag(Optional<WordTag>.none)
                ForEach(WordTag.allCases) { Text($0.title).tag(Optional($0)) }
            }
            Picker("時代区分", selection: $era) {
                Text("時代区分：すべて").tag(Optional<WordEra>.none)
                ForEach(WordEra.allCases) { Text($0.title).tag(Optional($0)) }
            }
        }
        .pickerStyle(.menu).font(TVTheme.font(13))
    }

    private var completionCard: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("使用 \(globalEncyclopedia.usedCount) / \(globalEncyclopedia.totalCount)語")
                        .font(TVTheme.font(18, relativeTo: .headline).weight(.bold))
                    Spacer()
                    Text("\(globalEncyclopedia.completionPercentage)%")
                        .font(TVTheme.number(21, relativeTo: .title2).weight(.bold))
                        .foregroundStyle(TVTheme.cyan)
                }
                ProgressView(value: globalEncyclopedia.completionFraction).tint(TVTheme.cyan)
                    .accessibilityLabel("全履歴で登録\(globalEncyclopedia.totalCount)語のうち\(globalEncyclopedia.usedCount)語を使用済み")
            }
        }
    }

    private func contextCard(_ originalSession: RecordingSession, totalCount: Int, usedCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("この会話に出たことば", systemImage: "text.bubble.fill")
                .font(TVTheme.font(14, relativeTo: .headline).weight(.bold))
            Text(originalSession.startedAt.formatted(date: .abbreviated, time: .shortened))
                .font(TVTheme.font(11, relativeTo: .caption))
                .foregroundStyle(TVTheme.secondary)
            if contextualSession == nil {
                Text("この履歴は削除されました。使用状況も更新されています。")
                    .font(TVTheme.font(13))
            } else {
                Text("\(usedCount)語を発見 · うち初登場は\(newWordIDs.count)語")
                    .font(TVTheme.font(13))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TVTheme.lime.opacity(0.55), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(TVTheme.ink.opacity(0.1)))
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(TVTheme.secondary)
            TextField("ことば・意味を検索", text: $search, prompt: Text("ことば・意味を検索").foregroundStyle(TVTheme.secondary))
                .font(TVTheme.font(14))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityLabel("図鑑のことば・意味を検索")
            if !search.isEmpty {
                Button { search = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(TVTheme.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("検索をクリア")
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, search.isEmpty ? 16 : 4)
        .frame(minHeight: 54)
        .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(TVTheme.ink.opacity(0.15)))
    }

    private func filterBar(totalCount: Int, usedCount: Int) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ForEach(WordUsageFilter.allCases) { item in
                    filterButton(item, count: count(for: item, totalCount: totalCount, usedCount: usedCount)).fixedSize(horizontal: true, vertical: false)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(WordUsageFilter.allCases) { item in
                    filterButton(item, count: count(for: item, totalCount: totalCount, usedCount: usedCount))
                }
            }
        }
    }

    private func filterButton(_ item: WordUsageFilter, count: Int) -> some View {
        Button { filter = item } label: {
            HStack(spacing: 5) {
                Text(session != nil && item == .used ? "今回出た語" : item.rawValue)
                Text("\(count)")
                    .font(TVTheme.number(11, relativeTo: .caption).weight(.bold))
            }
            .font(TVTheme.font(12, relativeTo: .caption).weight(.bold))
            .foregroundStyle(TVTheme.ink)
            .padding(.horizontal, 13)
            .frame(minHeight: 44)
            .background(filter == item ? TVTheme.lime : TVTheme.panel, in: Capsule())
            .overlay(Capsule().stroke(TVTheme.ink.opacity(filter == item ? 0.65 : 0.12), lineWidth: filter == item ? 1.5 : 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(filter == item ? .isSelected : [])
        .accessibilityLabel("\(item.rawValue)、\(count)語")
    }

    private func count(for item: WordUsageFilter, totalCount: Int, usedCount: Int) -> Int {
        switch item {
        case .all: return totalCount
        case .used: return usedCount
        case .unused: return totalCount - usedCount
        }
    }

    private func wordCard(_ entry: WordEntry, isNew: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: entry.isUsed ? "checkmark.circle.fill" : "circle.dashed")
                    .font(.title3)
                    .foregroundStyle(entry.isUsed ? TVTheme.cyan : TVTheme.secondary.opacity(0.6))
                    .accessibilityHidden(true)
                Spacer(minLength: 4)
                Text(isNew ? "NEW · 初登場" : (entry.isUsed ? "使用済み" : "未使用"))
                    .font(TVTheme.font(10, relativeTo: .caption2).weight(.bold))
                    .foregroundStyle(entry.isUsed ? TVTheme.cyan : TVTheme.secondary)
            }
            Text(entry.term.term)
                .font(TVTheme.displayFont(22, relativeTo: .title2))
                .foregroundStyle(TVTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(entry.term.explanation)
                .font(TVTheme.font(11, relativeTo: .caption))
                .foregroundStyle(TVTheme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                Text(session != nil ? (entry.isUsed ? "この会話で使用" : "この会話では未使用") : "\(entry.useCount)件の会話で使用")
                    .font(TVTheme.font(10, relativeTo: .caption2))
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(entry.isUsed ? TVTheme.cyan : TVTheme.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 182, alignment: .topLeading)
        .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(entry.isUsed ? TVTheme.cyan.opacity(0.5) : TVTheme.ink.opacity(0.1), lineWidth: entry.isUsed ? 1.5 : 1))
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    private var emptyState: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.title2).foregroundStyle(TVTheme.pink)
                Text(search.isEmpty ? (filter == .used ? "使用済みのことばはありません" : "未使用のことばはありません") : "該当することばがありません")
                    .font(TVTheme.font(16, relativeTo: .headline).weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(search.isEmpty ? "保存された字幕から、自動で判定します。" : "検索する文字や表示条件を変えてください。")
                    .font(TVTheme.font(13))
                    .foregroundStyle(TVTheme.secondary)
                NavigationLink { WordSuggestionView(term: search) } label: {
                    Label("ことばの追加を提案", systemImage: "plus.bubble")
                        .font(TVTheme.font(14).weight(.bold))
                }
            }
        }
    }
}

private enum WordUsageFilter: String, CaseIterable, Identifiable {
    case all = "すべて"
    case used = "使用済み"
    case unused = "未使用"

    var id: String { rawValue }
}

struct WordDetailView: View {
    let term: GlossaryTerm
    @State private var pageIndex = 0
    @EnvironmentObject private var history: HistoryStore

    private var entry: WordEntry? {
        history.encyclopedia.entries.first { $0.id == term.id }
    }

    private var sessions: [RecordingSession] { entry?.sessions ?? [] }

    var body: some View {
        let page = LibraryPage(totalCount: sessions.count, pageSize: 10, index: pageIndex)
        LibraryPagedScrollView(pageIndex: pageIndex) {
            VStack(alignment: .leading, spacing: 24) {
                definitionCard
                NavigationLink {
                    WordSuggestionView(term: term.term, explanation: term.explanation)
                } label: {
                    Label("このことばの解説を改善する", systemImage: "square.and.pencil")
                        .font(TVTheme.font(13).weight(.bold))
                }
                usageCard
                VStack(alignment: .leading, spacing: 14) {
                    Text("このことばが出た会話")
                        .font(TVTheme.font(17, relativeTo: .headline).weight(.bold))
                    if sessions.isEmpty {
                        TVPanel {
                            Text("保存された字幕に、このことばはまだありません。使用した会話は、ここに自動で表示されます。")
                                .font(TVTheme.font(14))
                                .foregroundStyle(TVTheme.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } else {
                        ForEach(Array(sessions[page.range])) { session in
                            NavigationLink { WordUsageContextView(term: term, session: session) } label: {
                                conversationCard(session)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if page.count > 1 {
                    HStack {
                        Button("前へ") { pageIndex = page.index - 1 }.disabled(page.index == 0)
                        Spacer()
                        Text("\(page.index + 1) / \(page.count)")
                        Spacer()
                        Button("次へ") { pageIndex = page.index + 1 }.disabled(page.index + 1 >= page.count)
                    }.font(TVTheme.font(14)).frame(minHeight: 44)
                }
                Text("会話の字幕から判定しています。同じ会話で何度使っても1件と数えます。履歴を削除すると、この一覧と図鑑の使用率にも反映されます。")
                    .font(TVTheme.font(11, relativeTo: .caption))
                    .foregroundStyle(TVTheme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .foregroundStyle(TVTheme.ink)
        .navigationTitle("ことばの解説")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var definitionCard: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 8) {
                    Image(systemName: "book.closed.fill").foregroundStyle(TVTheme.pink)
                    Text("TELOPPER DICTIONARY")
                        .font(TVTheme.number(10, relativeTo: .caption2).weight(.bold))
                        .tracking(1)
                        .foregroundStyle(TVTheme.secondary)
                }
                Text(term.term)
                    .font(TVTheme.displayFont(36, relativeTo: .largeTitle))
                    .fixedSize(horizontal: false, vertical: true)
                Text(term.explanation)
                    .font(TVTheme.font(18, relativeTo: .title3))
                    .lineSpacing(7)
                    .fixedSize(horizontal: false, vertical: true)
                Text("辞書解説")
                    .font(TVTheme.font(11, relativeTo: .caption).weight(.bold))
                    .foregroundStyle(TVTheme.cyan)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(TVTheme.cyan.opacity(0.08), in: Capsule())
                Text(([term.category.title, term.era.title] + term.tags.map(\.title)).joined(separator: " · "))
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                if let traits = term.conversationTags, !traits.isEmpty {
                    Label(traits.map(\.title).joined(separator: " · "), systemImage: "pentagon")
                        .font(TVTheme.font(12).weight(.bold))
                        .foregroundStyle(TVTheme.pink)
                        .accessibilityLabel("会話の特徴：\(traits.map(\.title).joined(separator: "、"))")
                }
                if let setting = term.settingTag {
                    Label("場面：\(setting.title)", systemImage: "mappin")
                        .font(TVTheme.font(12).weight(.bold))
                        .foregroundStyle(TVTheme.cyan)
                }
                if let period = term.periodTag {
                    Label("時代の手がかり：\(period.title)", systemImage: "clock")
                        .font(TVTheme.font(12).weight(.bold))
                        .foregroundStyle(TVTheme.cyan)
                }
                if let metadata = term.metadata {
                    if let source = metadata.dictionarySource {
                        Text(source).font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                    }
                    let years = VocabularyTimeline.trendYears(in: term)
                    if !years.isEmpty {
                        Text("流行した年：" + years.map { "\($0)年" }.joined(separator: "・"))
                            .font(TVTheme.font(13).weight(.bold))
                    } else if term.tags.contains(.trending) {
                        Text("流行した年：未確認").font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                    }
                    if let years = metadata.associatedYears, !years.isEmpty {
                        Text("関連する年：" + years.map { "\($0)年" }.joined(separator: "・"))
                            .font(TVTheme.font(12))
                    }
                    if !metadata.reading.isEmpty {
                        Text("読み：\(metadata.reading)").font(TVTheme.font(13))
                    }
                    ForEach(Array(metadata.sources.enumerated()), id: \.offset) { index, url in
                        Link("出典 \(index + 1)", destination: url)
                            .font(TVTheme.font(12))
                    }
                }
                if !term.aliases.isEmpty {
                    Divider().overlay(TVTheme.ink.opacity(0.1))
                    Text("同じことばとして扱う表現")
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.secondary)
                    Text(term.aliases.joined(separator: " / "))
                        .font(TVTheme.font(14))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var usageCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(sessions.isEmpty ? "まだ使用履歴はありません" : "字幕で使用済み", systemImage: sessions.isEmpty ? "circle.dashed" : "checkmark.circle.fill")
                .font(TVTheme.font(14, relativeTo: .headline).weight(.bold))
                .foregroundStyle(TVTheme.cyan)
            Text("\(sessions.count)件の会話で使用")
                .font(TVTheme.displayFont(23, relativeTo: .title2))
                .fixedSize(horizontal: false, vertical: true)
            if let lastUsedAt = entry?.lastUsedAt {
                Text("最後に使った日：\(lastUsedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(TVTheme.font(12, relativeTo: .caption))
                    .foregroundStyle(TVTheme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TVTheme.lime.opacity(0.6), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(TVTheme.ink.opacity(0.1)))
    }

    private func conversationCard(_ session: RecordingSession) -> some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 8) {
                    Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.secondary)
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(TVTheme.cyan)
                        .accessibilityHidden(true)
                }
                Text(session.title)
                    .font(TVTheme.font(17, relativeTo: .headline).weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(session.style.title) / \(TVTheme.duration(session.duration))")
                    .font(TVTheme.font(11, relativeTo: .caption))
                    .foregroundStyle(TVTheme.secondary)
                if let occurrence = WordUsageContext.occurrences(of: term, in: session).first {
                    Text("\(TVTheme.duration(occurrence.segment.startTime))付近 · 前後の字幕を見る")
                        .font(TVTheme.font(12).weight(.bold)).foregroundStyle(TVTheme.cyan)
                    Text("「\(occurrence.segment.text)」")
                        .font(TVTheme.font(13))
                        .foregroundStyle(TVTheme.ink)
                        .lineLimit(3)
                }
            }
            .contentShape(Rectangle())
        }
    }

}
