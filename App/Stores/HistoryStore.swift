import Combine
import Foundation
import TelopperCore

struct RecordingChallengeProgress: Codable {
    let completed: Int
    let total: Int

    init(_ challenge: WordChallenge) {
        completed = challenge.completed.count
        total = challenge.goalCount
    }

    var isComplete: Bool { total > 0 && completed == total }
}

struct RecordingDraft: Codable {
    let session: RecordingSession
    let knownTerms: Set<String>
    let challenge: RecordingChallengeProgress?
}

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var sessions: [RecordingSession] = []
    @Published var errorMessage: String?
    @Published private(set) var ignoredFileCount = 0
    @Published private(set) var encyclopedia = WordEncyclopedia(sessions: [])
    @Published private(set) var persona: ConversationPersona?
    @Published private(set) var wordRanking: [WordFrequency] = []
    @Published private(set) var conversationScenes: [ConversationSceneHistory] = []
    private var repository: SessionRepository?
    private var draftURL: URL? {
        repository?.directory.deletingLastPathComponent().appendingPathComponent("RecordingDraft.json")
    }
    private var isPreview = false

    init(previewSessions: [RecordingSession]? = nil, storageDirectory: URL? = nil) {
        if let previewSessions {
            isPreview = true
            sessions = previewSessions.sorted { $0.startedAt > $1.startedAt }
            updateInsights()
            return
        }
        do {
            let base = try storageDirectory ?? FileManager.default.url(for: .applicationSupportDirectory,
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
        if arguments.contains("-SCREENSHOT_MODE"), arguments.contains("-TELOPPER_EMPTY_HOME") {
            return HistoryStore(previewSessions: [])
        }
        let previewRoutes = ["-TELOPPER_DISCOVERY_SETTINGS", "-TELOPPER_WORD_CONTEXT", "-TELOPPER_HISTORY_MANAGER", "-TELOPPER_RECOVERY", "-TELOPPER_RESULTS", "-TELOPPER_SCENES", "-TELOPPER_PERIOD_RECAP", "-TELOPPER_HOME_DATA", "-TELOPPER_ENCYCLOPEDIA", "-TELOPPER_WORD_DETAIL",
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

    /// Deletes only the user's explicit selection and refreshes derived collections once.
    @discardableResult
    func delete(ids: Set<UUID>) -> Set<UUID> {
        let selected = sessions.filter { ids.contains($0.id) }
        if isPreview {
            sessions.removeAll { ids.contains($0.id) }
            updateInsights()
            return Set(selected.map(\.id))
        }
        guard let repository else { return [] }
        var removed: Set<UUID> = []
        for session in selected {
            do { try repository.delete(id: session.id); removed.insert(session.id) }
            catch { continue }
        }
        reload()
        if removed.count != selected.count {
            errorMessage = "一部の履歴を削除できませんでした。残った履歴を確認して、もう一度お試しください。"
        }
        return removed
    }

    func saveDraft(_ draft: RecordingDraft) {
        guard let draftURL else { return }
        do {
            try FileManager.default.createDirectory(at: draftURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(draft)
            try data.write(to: draftURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            // Keep the last atomic checkpoint. A normal stop still attempts the final save.
        }
    }

    func recoverDraft() -> RecordingDraft? {
        guard let draftURL, let data = try? Data(contentsOf: draftURL),
              let draft = try? JSONDecoder().decode(RecordingDraft.self, from: data) else { return nil }
        if sessions.contains(where: { $0.id == draft.session.id }) {
            discardDraft()
            return nil
        }
        return draft
    }

    func finishRecording(_ session: RecordingSession) -> Bool {
        guard save(session) else { return false }
        discardDraft()
        return true
    }

    func discardDraft() {
        guard let draftURL else { return }
        try? FileManager.default.removeItem(at: draftURL)
    }
    private func updateInsights() {
        encyclopedia = WordEncyclopedia(sessions: sessions)
        persona = ConversationPersona.make(from: encyclopedia)
        wordRanking = WordFrequency.topTen(in: sessions)
        conversationScenes = ConversationSceneHistory.discovered(in: sessions)
    }

}
