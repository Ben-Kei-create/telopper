import SwiftUI
import TelopperCore

struct HomeView: View {
    @EnvironmentObject private var history: HistoryStore
    @ScaledMetric(relativeTo: .body) private var rankingWordWidth: CGFloat = 92
    @State private var showingConsent = false
    @State private var consentCompleted = false
    @State private var showingOptions = false
    @State private var startAfterOptions = false
    @State private var recording: RecordingLaunch?
    @State private var checkedForDraft = false
    @State private var previewPage: PreviewPage?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("テロッパー")
                            .font(TVTheme.displayFont(32, relativeTo: .largeTitle))
                            .rotationEffect(.degrees(-2))
                        Spacer(minLength: 8)
                        Text("日本語")
                            .font(TVTheme.font(11, relativeTo: .caption).weight(.bold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(TVTheme.lime, in: Capsule())
                            .overlay(Capsule().stroke(TVTheme.ink, lineWidth: 2))
                    }
                    if history.ignoredFileCount > 0 || history.errorMessage != nil {
                        Text("一部の履歴を確認できません。ランキングと図鑑は読み込めた会話から集計しています。")
                            .font(TVTheme.font(12)).foregroundStyle(TVTheme.pink)
                        Button("履歴を再読み込み") { history.reload() }
                    }
                    if history.sessions.isEmpty {
                        firstConversation
                    } else {
                        previousConversation
                        if !history.wordRanking.isEmpty { ranking }
                    }
                    collectionLinks
                    if !history.sessions.isEmpty { stamp }

                }
                .padding(22)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .background(PopBackdrop())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    Button { showingOptions = true } label: {
                        Label("収録スタート", systemImage: "mic.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Text("1回の会話は10分まで · 音声保存なし")
                        .font(TVTheme.font(10, relativeTo: .caption2))
                        .foregroundStyle(TVTheme.secondary)
                }
                .padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 10)
                .frame(maxWidth: .infinity)
                .background(TVTheme.background)
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink { HistoryView() } label: {
                        Label("履歴", systemImage: "clock.arrow.circlepath")
                    }
                    NavigationLink { AboutView() } label: {
                        Label("設定と使い方", systemImage: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showingConsent, onDismiss: {
                if consentCompleted {
                    consentCompleted = false
                    recording = RecordingLaunch(isDemo: false)
                }
            }) {
                ConsentView {
                    consentCompleted = true
                    showingConsent = false
                }
            }
            .sheet(isPresented: $showingOptions, onDismiss: {
                if startAfterOptions {
                    startAfterOptions = false
                    showingConsent = true
                }
            }) {
                RecordingOptionsView {
                    startAfterOptions = true
                    showingOptions = false
                }
            }
            .sheet(item: $previewPage) { page in
                NavigationStack {
                    previewDestination(page)
                        .safeAreaInset(edge: .top) { if page != .suggestion { sampleBanner } }
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("閉じる") { previewPage = nil }
                            }
                        }
                }
            }
            .fullScreenCover(item: $recording) { launch in
                StudioView(style: .variety, isDemo: launch.isDemo, recoveredDraft: launch.recoveredDraft)
            }
            .safeAreaInset(edge: .top) {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-TELOPPER_HOME_DATA") { sampleBanner }
                #endif
            }
            .onAppear { history.reload() }
            .task {
                if !checkedForDraft {
                    checkedForDraft = true
                    if let draft = history.recoverDraft() {
                        recording = RecordingLaunch(isDemo: false, recoveredDraft: draft)
                        return
                    }
                }
                #if DEBUG
                let arguments = ProcessInfo.processInfo.arguments
                if arguments.contains("-SCREENSHOT_MODE") {
                    if arguments.contains("-TELOPPER_RECOVERY") {
                        recording = RecordingLaunch(isDemo: false, recoveredDraft: RecordingDraft(
                            session: PreviewFixtures.sessions[0], knownTerms: [], challenge: nil))
                    } else if arguments.contains("-TELOPPER_DEMO") || arguments.contains("-TELOPPER_CHALLENGE_DEMO") || arguments.contains("-TELOPPER_CHALLENGE_ROUND") {
                        recording = RecordingLaunch(isDemo: true)
                    } else if arguments.contains("-TELOPPER_CONSENT") {
                        showingConsent = true
                    } else if arguments.contains("-TELOPPER_OPTIONS") {
                        showingOptions = true
                    } else if arguments.contains("-TELOPPER_SUGGESTION") {
                        previewPage = .suggestion
                    } else if arguments.contains("-TELOPPER_SCENES") {
                        previewPage = .scenes
                    } else if arguments.contains("-TELOPPER_PERIOD_RECAP") {
                        previewPage = .periodRecap
                    } else if arguments.contains("-TELOPPER_RESULTS") {
                        previewPage = .results
                    } else if arguments.contains("-TELOPPER_ENCYCLOPEDIA") {
                        previewPage = .encyclopedia
                    } else if arguments.contains("-TELOPPER_WORD_DETAIL") {
                        previewPage = .wordDetail
                    } else if arguments.contains("-TELOPPER_SESSION_WORDS") {
                        previewPage = .sessionWords
                    } else if arguments.contains("-TELOPPER_SESSION_DETAIL") {
                        previewPage = .sessionDetail
                    }
                }
                #endif
            }
        }
        .foregroundStyle(TVTheme.ink)
    }

    private var firstConversation: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("いつもの会話を、どうぞ。")
                .font(TVTheme.displayFont(24, relativeTo: .title2))
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 0) {
                Text("※ サウナ")
                    .font(TVTheme.displayFont(25, relativeTo: .title2))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).background(TVTheme.lime)
                Text("高温の室内で体を温める温浴の一種。")
                    .font(TVTheme.font(16).weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).background(TVTheme.panel)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(TVTheme.ink, lineWidth: 3))
            Text("週末はサウナに行こうよ。")
                .font(TVTheme.displayFont(24, relativeTo: .title2))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16).background(TVTheme.ink, in: RoundedRectangle(cornerRadius: 12))
            Text("字幕とテロップの表示例")
                .font(TVTheme.font(11)).foregroundStyle(TVTheme.secondary)
        }
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private var collectionLinks: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) { collectionDestinations }
            VStack(alignment: .leading, spacing: 8) { collectionDestinations }
        }
        .font(TVTheme.font(15).weight(.bold))
    }

    @ViewBuilder private var collectionDestinations: some View {
        NavigationLink { WordEncyclopediaView() } label: {
            collectionLabel("ことば図鑑", illustration: "word_book")
        }
        NavigationLink { ConversationSceneEncyclopediaView() } label: {
            collectionLabel("会話図鑑", illustration: "conversation_book")
        }
    }

    private func collectionLabel(_ title: String, illustration: String) -> some View {
        HStack(spacing: 8) {
            TVIllustration(illustration).frame(width: 42, height: 56)
            Text(title).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 56)
        .contentShape(Rectangle())
    }

    private var previousConversation: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeading("前回の会話", symbol: "clock.arrow.circlepath")
            if let session = history.sessions.first {
                NavigationLink { SessionDetailView(session: session) } label: {
                    TVPanel {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                            Text(session.title)
                                .font(TVTheme.font(18, relativeTo: .headline).weight(.bold))
                                .lineLimit(2)
                            HStack {
                                Text("\(TVTheme.duration(session.duration)) · テロップ\(session.telops.count)枚")
                                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
            } else {
                TVPanel {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("まだ会話の履歴はありません")
                            .font(TVTheme.font(16, relativeTo: .headline).weight(.bold))
                        Text("収録した会話を、ここから振り返れます。")
                            .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                    }
                }
            }
        }
    }

    private var ranking: some View {
        let maximum = history.wordRanking.first?.count ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            sectionHeading("よく出ることば TOP10", symbol: "chart.bar.fill")
            TVPanel {
                VStack(spacing: 0) {
                    ForEach(0..<history.wordRanking.count, id: \.self) { index in
                        if index < history.wordRanking.count {
                            let word = history.wordRanking[index]
                            NavigationLink { WordDetailView(term: word.term) } label: {
                                rankingRow(index: index, word: word, maximum: maximum)
                            }
                            .buttonStyle(.plain)
                        } else {
                            rankingRow(index: index, word: nil, maximum: maximum)
                        }
                        if index < history.wordRanking.count - 1 { Divider().overlay(TVTheme.ink.opacity(0.08)) }
                    }
                }
            }
            Text("保存した会話全体の字幕に出た登録語を、登場回数で集計しています。")
                .font(TVTheme.font(11, relativeTo: .caption))
                .foregroundStyle(TVTheme.secondary)
        }
    }

    private func rankingRow(index: Int, word: WordFrequency?, maximum: Int) -> some View {
        let rank = Text("\(index + 1)")
            .font(TVTheme.number(15, relativeTo: .headline).weight(.bold))
            .frame(width: 32, height: 32)
            .background(index < 3 ? TVTheme.lime : TVTheme.background, in: Circle())
        let term = Text(word?.term.term ?? "-")
            .font(TVTheme.font(15).weight(.bold))
            .fixedSize(horizontal: false, vertical: true)
        let count = Text(word.map { "\($0.count)回" } ?? "-")
        let countColumn = Text("\(maximum)回")
            .hidden()
            .overlay(alignment: .trailing) { count }
            .font(TVTheme.font(12).monospacedDigit())
            .foregroundStyle(TVTheme.secondary)
            .fixedSize()
        let fraction = CGFloat(word?.count ?? 0) / CGFloat(max(1, maximum))
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                rank
                term.frame(width: rankingWordWidth, alignment: .leading)
                rankingBar(fraction: fraction).frame(minWidth: 44)
                countColumn
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    rank
                    term.frame(maxWidth: .infinity, alignment: .leading)
                    countColumn
                }
                if word != nil {
                    rankingBar(fraction: fraction).padding(.leading, 42)
                }
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(word.map { "\(index + 1)位、\($0.term.term)、\($0.count)回" } ?? "\(index + 1)位、データなし")
    }

    private func rankingBar(fraction: CGFloat) -> some View {
        GeometryReader { geometry in
            Capsule().fill(TVTheme.background)
                .overlay(alignment: .leading) {
                    Capsule().fill(TVTheme.pink)
                        .frame(width: geometry.size.width * fraction)
                }
        }
        .frame(height: 10)
        .opacity(fraction > 0 ? 1 : 0)
        .accessibilityHidden(true)
    }

    private var stamp: some View {
        let encyclopedia = history.encyclopedia
        let current = VocabularyStamp(usedCount: encyclopedia.usedCount, totalCount: encyclopedia.totalCount)
        return VStack(alignment: .leading, spacing: 12) {
            sectionHeading("語彙力スタンプ", symbol: "seal.fill")
            NavigationLink { WordEncyclopediaView() } label: {
                TVPanel {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 10) {
                            TVIllustration(current.illustrationName).frame(width: 80, height: 80)
                            Text(current.title)
                                .font(TVTheme.displayFont(23, relativeTo: .title2))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text("ことば図鑑 \(encyclopedia.completionPercentage)% · \(encyclopedia.usedCount) / \(encyclopedia.totalCount)語")
                            .font(TVTheme.font(13).weight(.bold))
                        ProgressView(value: encyclopedia.completionFraction).tint(TVTheme.pink)
                        if let goal = [3, 10, 30, 50].first(where: { $0 > encyclopedia.usedCount }) {
                            Text("\(goal)語コレクションまで、あと\(goal - encyclopedia.usedCount)語")
                                .font(TVTheme.font(13).weight(.bold))
                        }
                        if let next = current.next {
                            Text(current == .starting ? "次は「\(next.title)」 · まずは1語" : "次は「\(next.title)」 · 図鑑\(next.rawValue)%から")
                                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                        }
                        Label("ことば図鑑を見る", systemImage: "arrow.up.right")
                            .font(TVTheme.font(13).weight(.bold))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func sectionHeading(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(TVTheme.displayFont(17, relativeTo: .headline))
    }

    private var sampleBanner: some View {
        Text("プレビュー用のサンプル履歴")
            .font(TVTheme.font(10, relativeTo: .caption2))
            .frame(maxWidth: .infinity).padding(6).background(TVTheme.lime)
    }

    @ViewBuilder
    private func previewDestination(_ page: PreviewPage) -> some View {
        #if DEBUG
        switch page {
        case .encyclopedia: WordEncyclopediaView()
        case .wordDetail: WordDetailView(term: GlossaryCatalog.defaultTerms[0])
        case .sessionWords: WordEncyclopediaView(session: PreviewFixtures.sessions[0])
        case .sessionDetail: SessionDetailView(session: PreviewFixtures.sessions[0])
        case .suggestion: WordSuggestionView()
        case .scenes: ConversationSceneEncyclopediaView()
        case .periodRecap: SessionDetailView(session: PreviewFixtures.periodSession)
        case .results:
            ScrollView {
                RecordingResultsView(session: PreviewFixtures.sessions[0], knownTerms: [], isSaved: true)
                    .padding(24)
            }
        }
        #else
        EmptyView()
        #endif
    }
}

private struct RecordingLaunch: Identifiable {
    let id = UUID()
    let isDemo: Bool
    var recoveredDraft: RecordingDraft? = nil
}

private enum PreviewPage: String, Identifiable {
    case encyclopedia, wordDetail, sessionWords, sessionDetail, suggestion, scenes, periodRecap, results
    var id: String { rawValue }
}
