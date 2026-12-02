import Combine
import Foundation
import TelopperCore

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var sessions: [RecordingSession] = []
    @Published var errorMessage: String?
    @Published private(set) var ignoredFileCount = 0
    private var repository: SessionRepository?

    init() {
        do {
            let base = try FileManager.default.url(for: .applicationSupportDirectory,
                                                  in: .userDomainMask, appropriateFor: nil, create: true)
            repository = SessionRepository(directory: base.appendingPathComponent("Telopper/Sessions", isDirectory: true))
            reload()
        } catch {
            errorMessage = "履歴の保存先を開けませんでした。空き容量を確認してください。"
        }
    }

    func reload() {
        guard let repository else { return }
        do {
            let result = try repository.list()
            sessions = result.sessions
            ignoredFileCount = result.ignoredFileCount
            errorMessage = nil
        } catch {
            errorMessage = "履歴を読み込めませんでした。もう一度お試しください。"
        }
    }

    @discardableResult
    func save(_ session: RecordingSession) -> Bool {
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
        guard let repository else { return }
        do {
            try repository.delete(id: session.id)
            reload()
        } catch {
            errorMessage = "履歴を削除できませんでした。もう一度お試しください。"
        }
    }
}
