import SwiftUI
import TelopperCore

struct HomeView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var preferences: RecordingPreferences
    @AppStorage("vocabularyQuizTitle") private var vocabularyQuizTitle = ""
    @AppStorage("voiceTutorialIntroduced") private var voiceTutorialIntroduced = false
    @State private var showingTutorial = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // The individual card modifiers observe frames; the dashboard does not rebuild at 20 Hz.
    @State private var waterMotion = HomeWaterMotion()
    @State private var homeVisible = false

    @AppStorage("wordDiscoveryOnboarded") private var wordDiscoveryOnboarded = false
    @State private var showingWordOnboarding = false
    @State private var showingConsent = false
    @State private var consentCompleted = false
    @State private var showingOptions = false
    @State private var startAfterOptions = false
    @State private var recording: RecordingLaunch?
    @State private var checkedForDraft = false
    @State private var previewPage: PreviewPage?

    var body: some View {
        VStack(spacing: 0) {
            NavigationStack {
                GeometryReader { geometry in
                    ViewThatFits(in: .vertical) {
                        dashboard(compact: geometry.size.height < 650)
                            .fixedSize(horizontal: false, vertical: true)
                        ScrollView {
                            dashboard(compact: true)
                                .environment(\.waterFloatSwipesEnabled, false)
                        }
                    }
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
                }
                .background(PopBackdrop())
                .onAppear { homeVisible = true }
                .onDisappear { homeVisible = false }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Button { preferences.beginSession(); showingOptions = true } label: {
                        Label("収録スタート", systemImage: "mic.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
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
                .sheet(isPresented: $showingTutorial, onDismiss: { voiceTutorialIntroduced = true }) {
                    VoiceTutorialView()
                }
                .sheet(isPresented: $showingWordOnboarding, onDismiss: {
                    wordDiscoveryOnboarded = true
                    if !voiceTutorialIntroduced { showingTutorial = true }
                }) {
                    NavigationStack {
                        WordDiscoveryPreferencesView(onboarding: true) { wordDiscoveryOnboarded = true }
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
                            .safeAreaInset(edge: .top) { if page != .suggestion && page != .plus { sampleBanner } }
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button("閉じる") { previewPage = nil }
                                }
                            }
                    }
                }
                .fullScreenCover(item: $recording, onDismiss: { preferences.endSession() }) { launch in
                    StudioView(style: .variety, isDemo: launch.isDemo, recoveredDraft: launch.recoveredDraft)
                }
                .safeAreaInset(edge: .top) {
                    #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("-TELOPPER_HOME_DATA") || ProcessInfo.processInfo.arguments.contains("-TELOPPER_EMPTY_HOME") { sampleBanner }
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
                    if !wordDiscoveryOnboarded && !ProcessInfo.processInfo.arguments.contains("-SCREENSHOT_MODE") {
                        showingWordOnboarding = true
                    } else if !voiceTutorialIntroduced && !ProcessInfo.processInfo.arguments.contains("-SCREENSHOT_MODE") {
                        showingTutorial = true
                    }
                    #if DEBUG
                    let arguments = ProcessInfo.processInfo.arguments
                    if arguments.contains("-SCREENSHOT_MODE") {
                        if arguments.contains("-TELOPPER_TUTORIAL") {
                            showingTutorial = true
                        } else if arguments.contains("-TELOPPER_RECOVERY") {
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
                        } else if arguments.contains("-TELOPPER_PLUS_PREVIEW") {
                            previewPage = .plus
                        } else if arguments.contains("-TELOPPER_DISCOVERY_SETTINGS") {
                            previewPage = .discoverySettings
                        } else if arguments.contains("-TELOPPER_WORD_CONTEXT") {
                            previewPage = .wordContext
                        } else if arguments.contains("-TELOPPER_HISTORY_MANAGER") {
                            previewPage = .historyManager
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
            TestAdBar()
        }
        .background(TVTheme.panel)
        .onChange(of: waterMotionEnabled, initial: true) { _, enabled in
            waterMotion.setActive(enabled)
        }
        .onDisappear { waterMotion.setActive(false) }
    }

    private var waterMotionEnabled: Bool {
        homeVisible && scenePhase == .active && !reduceMotion && recording == nil &&
        !showingOptions && !showingConsent && !showingWordOnboarding && !showingTutorial && previewPage == nil
    }

    private func dashboard(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 10 : 14) {
            HStack(alignment: .center, spacing: 12) {
                Image("HomeWordmark")
                    .resizable().scaledToFit()
                    .frame(maxWidth: compact ? 208 : 238)
                    .accessibilityLabel("テロッパー")
                    .accessibilityAddTraits(.isHeader)
                    .layoutPriority(1)
                Text(homeTitle)
                    .font(TVTheme.font(compact ? 12 : 13).weight(.bold))
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(minHeight: compact ? 52 : 60)
            if history.ignoredFileCount > 0 || history.errorMessage != nil {
                Button("一部の履歴を確認できません · 再読み込み") { history.reload() }
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.pink).frame(minHeight: 44)
            }
            vocabularyCard(compact: compact)
                .waterFloat(waterMotion, layer: 0)
            ranking(compact: compact)
            HStack(spacing: 10) {
                NavigationLink { WordEncyclopediaView() } label: {
                    collectionLabel("ことば図鑑", illustration: "word_book")
                }.waterFloat(waterMotion, layer: 3)
                NavigationLink { ConversationSceneEncyclopediaView() } label: {
                    collectionLabel("会話図鑑", illustration: "conversation_book")
                }.waterFloat(waterMotion, layer: 4)
            }.buttonStyle(CardPressStyle())
            dailyWordCard(compact: compact)
                .waterFloat(waterMotion, layer: 5)
            vocabularyQuizCard
        }
        .padding(.horizontal, 18).padding(.vertical, compact ? 10 : 14)
        .frame(maxWidth: 680).frame(maxWidth: .infinity)
    }

    private var homeTitle: String {
        if !vocabularyQuizTitle.isEmpty { return vocabularyQuizTitle }
        return history.persona.map { "あなたは\n\($0.title)" } ?? "あなたは\nどんな人？"
    }

    private var vocabularyQuizCard: some View {
        NavigationLink {
            VocabularyQuizView { vocabularyQuizTitle = $0 }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "text.book.closed")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 34, height: 34)
                    .background(TVTheme.lime, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("語彙力診断テスト")
                        .font(TVTheme.displayFont(16, relativeTo: .headline))
                    Text("全\(VocabularyQuiz.questionCount)問・3択")
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(TVTheme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(TVTheme.ink.opacity(0.14)))
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(CardPressStyle())
    }

    private func vocabularyCard(compact: Bool) -> some View {
        let encyclopedia = history.encyclopedia
        let current = VocabularyStamp(usedCount: encyclopedia.usedCount, totalCount: encyclopedia.totalCount)
        let goal = [3, 10, 30, 50, 100, 250, 500, 1_000, 2_500, 5_000, 10_000].first { $0 > encyclopedia.usedCount } ?? max(1, encyclopedia.usedCount)
        return HomeSurface {
            HStack(spacing: 12) {
                TVIllustration(current.illustrationName).frame(width: compact ? 54 : 64, height: compact ? 54 : 64)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("語彙力").font(TVTheme.font(13).weight(.bold))
                        Spacer()
                        Text("\(encyclopedia.usedCount)語を発見")
                            .font(TVTheme.font(11)).foregroundStyle(TVTheme.secondary)
                    }
                    Text(current.title).font(TVTheme.displayFont(compact ? 18 : 20, relativeTo: .headline))
                        .fixedSize(horizontal: false, vertical: true)
                    ProgressView(value: Double(encyclopedia.usedCount), total: Double(goal)).tint(TVTheme.pink)
                        .accessibilityLabel("小目標\(goal)語のうち\(encyclopedia.usedCount)語")
                    Text("\(goal)語まであと\(max(0, goal - encyclopedia.usedCount))語")
                        .font(TVTheme.font(10, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
                }
            }
        }
    }


    private var dailyWord: GlossaryTerm? {
        // A small familiar-word pool makes the invitation useful in everyday conversation.
        // Rotate by local calendar day, preferring words the user has yet to collect.
        let pool = ["一期一会", "余韻", "試行錯誤", "十人十色", "温故知新", "一石二鳥", "臨機応変",
                    "好奇心", "サウナ", "コスパ", "水入らず", "手持ち無沙汰", "行き当たりばったり", "肩の荷が下りる"]
        let entries = history.encyclopedia.entries
        let familiar = pool.compactMap { name in entries.first { $0.term.term == name } }
        let unused = familiar.filter { !$0.isUsed }
        let choices = unused.isEmpty ? familiar : unused
        guard !choices.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return choices[day % choices.count].term
    }

    @ViewBuilder
    private func dailyWordCard(compact: Bool) -> some View {
        if let word = dailyWord {
            NavigationLink { WordDetailView(term: word) } label: {
                VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                    HStack {
                        Text("今日のひとこと").font(TVTheme.font(11).weight(.bold))
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.caption.weight(.bold))
                    }.foregroundStyle(TVTheme.secondary)
                    Text(word.term)
                        .font(TVTheme.displayFont(compact ? 18 : 20, relativeTo: .headline))
                    Text(word.explanation).font(TVTheme.font(12))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(compact ? 12 : 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(TVTheme.ink.opacity(0.1)))
                .contentShape(RoundedRectangle(cornerRadius: 18))
            }.buttonStyle(CardPressStyle())
        }
    }

    private func ranking(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("使う言葉TOP3").font(TVTheme.displayFont(16, relativeTo: .headline))
            HStack(alignment: .top, spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    if index < history.wordRanking.count {
                        let word = history.wordRanking[index]
                        NavigationLink { WordDetailView(term: word.term) } label: {
                            rankingTile(index: index, word: word, compact: compact)
                        }.buttonStyle(CardPressStyle())
                            .waterFloat(waterMotion, layer: Double(index + 1))
                    } else {
                        rankingTile(index: index, word: nil, compact: compact)
                            .waterFloat(waterMotion, layer: Double(index + 1))
                    }
                }
            }
        }
    }

    private func rankingTile(index: Int, word: WordFrequency?, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("\(index + 1)")
                .font(TVTheme.number(12).weight(.bold))
                .frame(width: 24, height: 24).background(TVTheme.lime, in: Circle())
            Text(word?.term.term ?? "−")
                .font(TVTheme.displayFont(compact ? 15 : 17, relativeTo: .headline))
                .lineLimit(2).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: compact ? 23 : 26, alignment: .leading)
            Text(word.map { "\($0.count)回" } ?? "−")
                .font(TVTheme.font(11)).foregroundStyle(TVTheme.secondary)
        }
        .padding(11).frame(maxWidth: .infinity, alignment: .leading)
        .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(TVTheme.ink.opacity(0.1)))
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(word.map { "\(index + 1)位、\($0.term.term)、\($0.count)回" } ?? "\(index + 1)位、データなし")
    }

    private func collectionLabel(_ title: String, illustration: String) -> some View {
        HStack(spacing: 7) {
            TVIllustration(illustration).frame(width: 30, height: 42)
            Text(title).font(TVTheme.font(14).weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(10).frame(maxWidth: .infinity, minHeight: 62)
        .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(TVTheme.ink.opacity(0.1)))
        .contentShape(RoundedRectangle(cornerRadius: 18))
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
        case .discoverySettings: WordDiscoveryPreferencesView()
        case .wordContext: WordUsageContextView(term: GlossaryCatalog.defaultTerms[0], session: PreviewFixtures.sessions[0])
        case .historyManager: HistoryView()
        case .encyclopedia: WordEncyclopediaView()
        case .wordDetail:
            if let term = GlossaryCatalog.defaultTerms.first(where: { $0.id == "VHS" }) {
                WordDetailView(term: term)
            }
        case .sessionWords: WordEncyclopediaView(session: PreviewFixtures.sessions[0])
        case .sessionDetail: SessionDetailView(session: PreviewFixtures.sessions[0])
        case .suggestion: WordSuggestionView()
        case .plus: PlusPlanPreview()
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
    case encyclopedia, wordDetail, sessionWords, sessionDetail, suggestion, scenes, periodRecap, results, discoverySettings, wordContext, historyManager, plus
    var id: String { rawValue }
}

private struct HomeSurface<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        content().padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(TVTheme.ink.opacity(0.1)))
            .contentShape(RoundedRectangle(cornerRadius: 22))
    }
}
