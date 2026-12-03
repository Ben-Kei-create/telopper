import Combine
import Foundation
import TelopperCore

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var sessions: [RecordingSession] = []
    @Published var errorMessage: String?
    @Published private(set) var ignoredFileCount = 0
    @Published private(set) var encyclopedia = WordEncyclopedia(sessions: [])
    @Published private(set) var wordRanking: [WordFrequency] = []
    @Published private(set) var conversationScenes: [ConversationSceneHistory] = []
    private var repository: SessionRepository?
    private var isPreview = false

    init(previewSessions: [RecordingSession]? = nil) {
        if let previewSessions {
            isPreview = true
            sessions = previewSessions.sorted { $0.startedAt > $1.startedAt }
            updateInsights()
            return
        }
        do {
            let base = try FileManager.default.url(for: .applicationSupportDirectory,
                                                  in: .userDomainMask, appropriateFor: nil, create: true)
            repository = SessionRepository(directory: base.appendingPathComponent("Telopper/Sessions", isDirectory: true))
            reload()
        } catch {
            errorMessage = "履歴の保存先を開けませんでした。空き容量を確認してください。"
        }
    }

    static func makeForLaunch() -> HistoryStore {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let previewRoutes = ["-TELOPPER_RESULTS", "-TELOPPER_SCENES", "-TELOPPER_PERIOD_RECAP", "-TELOPPER_HOME_DATA", "-TELOPPER_ENCYCLOPEDIA", "-TELOPPER_WORD_DETAIL",
                             "-TELOPPER_SESSION_WORDS", "-TELOPPER_SESSION_DETAIL"]
        if arguments.contains("-SCREENSHOT_MODE"), previewRoutes.contains(where: arguments.contains) {
            return HistoryStore(previewSessions: PreviewFixtures.sessions)
        }
        #endif
        return HistoryStore()
    }

    func reload() {
        guard let repository else { return }
        do {
            let result = try repository.list()
            sessions = result.sessions
            updateInsights()
            ignoredFileCount = result.ignoredFileCount
            errorMessage = nil
        } catch {
            errorMessage = "履歴を読み込めませんでした。もう一度お試しください。"
        }
    }

    @discardableResult
    func save(_ session: RecordingSession) -> Bool {
        if isPreview {
            sessions.removeAll { $0.id == session.id }
            sessions.append(session)
            sessions.sort { $0.startedAt > $1.startedAt }
            updateInsights()
            return true
        }
        guard let repository else {
            errorMessage = "保存先を利用できません。アプリを開き直してください。"
            return false
        }
        do {
            try repository.save(session)
            reload()
            return true
        } catch {
            errorMessage = "履歴を保存できませんでした。空き容量を確認して、保存を再試行してください。"
            return false
        }
    }

    func delete(_ session: RecordingSession) {
        if isPreview {
            sessions.removeAll { $0.id == session.id }
            updateInsights()
            return
        }
        guard let repository else { return }
        do {
            try repository.delete(id: session.id)
            reload()
        } catch {
            errorMessage = "履歴を削除できませんでした。もう一度お試しください。"
        }
    }
    private func updateInsights() {
        encyclopedia = WordEncyclopedia(sessions: sessions)
        wordRanking = WordFrequency.topTen(in: sessions)
        conversationScenes = ConversationSceneHistory.discovered(in: sessions)
    }

}
