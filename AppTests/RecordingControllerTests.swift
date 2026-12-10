import AVFoundation
import TelopperCore
import UIKit
import XCTest
@testable import Telopper

@MainActor
final class RecordingControllerTests: XCTestCase {
    func testVoiceTutorialUsesRecognizedSpeechWithNoDraftOrHistoryWrite() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        var progress = VoiceTutorialProgress()
        controller.start(style: .variety, catalog: VoiceTutorialProgress.catalog) { _ in false }
        await waitForStart(controller)
        speech.onUpdate?("週末は楽しい。", false)
        progress.receive(controller.activeTelops)
        XCTAssertFalse(progress.isComplete)
        speech.onUpdate?(VoiceTutorialProgress.sample, false)
        progress.receive(controller.activeTelops)
        XCTAssertTrue(progress.isComplete)
        XCTAssertEqual(Set(progress.cards.map(\.term)), VoiceTutorialProgress.targetIDs)
        controller.stop()
        XCTAssertFalse(controller.saved)
        XCTAssertEqual(controller.state, .finished)
    }

    func testRecordingKeepsTheStartingVocabularySnapshotAndDemoClearsIt() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        controller.start(style: .variety, knownTerms: ["サウナ"]) { _ in true }
        await waitForStart(controller)
        speech.onUpdate?("サウナで整った。", false)
        controller.stop()
        XCTAssertEqual(controller.knownTermsAtStart, ["サウナ"])
        let results = RecordingResults(session: controller.session!, knownTerms: controller.knownTermsAtStart)
        XCTAssertEqual(results.newWords.map(\.id), ["整う"])
        controller.startDemo(style: .variety)
        XCTAssertTrue(controller.knownTermsAtStart.isEmpty)
        controller.stop()
    }

    func testRecognitionFailureSavesLatestCaptionBeforePublishingFailure() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        var writes: [RecordingSession] = []
        controller.start(style: .variety) { [weak controller] session in
            XCTAssertEqual(controller?.state, .recording)
            writes.append(session)
            return true
        }
        await waitForStart(controller)
        speech.onUpdate?("サウナで整う", false)
        speech.onFailure?("認識が中断されました")
        XCTAssertEqual(controller.state, .failed)
        XCTAssertTrue(controller.saved)
        XCTAssertEqual(writes.count, 1)
        XCTAssertEqual(writes.first?.segments.map(\.text), ["サウナで整う"])
        XCTAssertEqual(controller.session, writes.first)
        controller.stop()
        controller.retrySave()
        XCTAssertEqual(writes.count, 1)
    }

    func testFailedSaveCanRetryTheSameSessionWithoutDuplicatingCaptions() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        var writes: [RecordingSession] = []
        controller.start(style: .information) { session in
            writes.append(session)
            return writes.count > 1
        }
        await waitForStart(controller)
        speech.onUpdate?("エモいね", false)
        controller.stop()
        XCTAssertEqual(controller.state, .finished)
        XCTAssertFalse(controller.saved)
        controller.retrySave()
        XCTAssertTrue(controller.saved)
        XCTAssertEqual(writes.count, 2)
        XCTAssertEqual(writes.first, writes.last)
        XCTAssertEqual(writes.last?.segments.count, 1)
    }

    func testBackgroundKeepsCaptureAndCheckpointsUntilTheTimeLimit() async {
        let speech = SpeechStub()
        var uptime: TimeInterval = 100
        let controller = RecordingController(speech: speech, uptime: { uptime })
        var drafts: [RecordingDraft] = []
        var writes: [RecordingSession] = []
        controller.start(style: .variety, persistDraft: { drafts.append($0) }) { writes.append($0); return true }
        await waitForStart(controller)
        XCTAssertEqual(speech.startContexts, [[]])
        speech.onUpdate?("タイパがいい", false)
        let stops = speech.stopCount
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        for _ in 0..<100 where drafts.count < 2 { await Task.yield() }
        XCTAssertEqual(controller.state, .recording)
        XCTAssertEqual(drafts.last?.session.segments.first?.text, "タイパがいい")
        XCTAssertTrue(writes.isEmpty)

        uptime += 46
        controller.tick()
        XCTAssertEqual(speech.startCount, 1)
        XCTAssertEqual(speech.restartCount, 1)
        XCTAssertEqual(speech.restartContexts, [[]])
        XCTAssertEqual(speech.stopCount, stops)
        speech.onUpdate?("サウナの話", false)
        uptime += 3
        controller.tick()
        XCTAssertEqual(drafts.last?.session.segments.map(\.text), ["タイパがいい", "サウナの話"])

        uptime += 551
        controller.tick()
        XCTAssertEqual(controller.state, .finished)
        XCTAssertEqual(writes.first?.id, drafts.first?.session.id)
        XCTAssertEqual(writes.first?.duration, 600)
        XCTAssertTrue(controller.saved)
    }

    func testRecoveredDraftOpensResultsWithoutRestartingTheMicrophone() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let originalHistory = HistoryStore(storageDirectory: directory)
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        controller.start(style: .variety, knownTerms: ["サウナ"], challengeEnabled: true,
                         persistDraft: { originalHistory.saveDraft($0) }) { _ in true }
        await waitForStart(controller)
        speech.onUpdate?("サウナで整った。", false)
        controller.enterBackground()
        let reopenedHistory = HistoryStore(storageDirectory: directory)
        XCTAssertTrue(reopenedHistory.sessions.isEmpty)
        let draft = try XCTUnwrap(reopenedHistory.recoverDraft())
        controller.stop()

        let reopened = RecordingController(speech: speech)
        reopened.restore(draft) { session in
            XCTAssertEqual(session, draft.session)
            return reopenedHistory.finishRecording(session)
        }
        XCTAssertEqual(reopened.state, .finished)
        XCTAssertEqual(reopened.session?.segments.map(\.text), ["サウナで整った。"])
        XCTAssertEqual(reopened.knownTermsAtStart, ["サウナ"])
        XCTAssertEqual(reopened.challengeProgress?.total, 15)
        XCTAssertEqual(speech.startCount, 1)
        XCTAssertTrue(reopened.saved)
        XCTAssertNil(reopenedHistory.recoverDraft())
        XCTAssertEqual(reopenedHistory.sessions.map(\.id), [draft.session.id])
    }

    func testAudioInterruptionSavesAndStopsCapture() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        var writes = 0
        controller.start(style: .variety) { _ in writes += 1; return true }
        await waitForStart(controller)
        speech.onUpdate?("伏線だった", false)
        let stopsBeforeInterruption = speech.stopCount
        NotificationCenter.default.post(name: AVAudioSession.interruptionNotification, object: nil,
            userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
        for _ in 0..<100 where controller.state == .recording { await Task.yield() }
        XCTAssertEqual(controller.state, .failed)
        XCTAssertEqual(writes, 1)
        XCTAssertGreaterThan(speech.stopCount, stopsBeforeInterruption)
    }

    func testPermissionOrMicrophoneFailureDoesNotSaveAnEmptyRecording() async {
        for failAtPermission in [true, false] {
            let speech = SpeechStub()
            speech.failAtPermission = failAtPermission
            speech.failAtStart = !failAtPermission
            let controller = RecordingController(speech: speech)
            var writes = 0
            controller.start(style: .variety) { _ in writes += 1; return true }
            await waitForStart(controller)
            XCTAssertEqual(controller.state, .failed)
            XCTAssertNil(controller.session)
            XCTAssertEqual(writes, 0)
        }
    }

    func testCancelledPermissionRequestCannotStartCaptureLater() async {
        let speech = SpeechStub()
        speech.suspendPermissions = true
        let controller = RecordingController(speech: speech)
        controller.start(style: .variety) { _ in XCTFail("Cancelled preparation must not save"); return true }
        for _ in 0..<100 where speech.permissionContinuation == nil { await Task.yield() }
        XCTAssertNotNil(speech.permissionContinuation)
        controller.stop()
        speech.permissionContinuation?.resume()
        speech.permissionContinuation = nil
        for _ in 0..<10 { await Task.yield() }
        XCTAssertEqual(controller.state, .finished)
        XCTAssertEqual(speech.startCount, 0)
        XCTAssertNil(controller.session)
    }

    func testDemoAfterRealRecordingDoesNotReuseItsSaveHandler() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        var writes = 0
        controller.start(style: .variety) { _ in writes += 1; return true }
        await waitForStart(controller)
        controller.stop()
        XCTAssertEqual(writes, 1)
        controller.startDemo(style: .information)
        speech.onUpdate?("サンプル", true)
        controller.stop()
        XCTAssertEqual(writes, 1)
        XCTAssertNil(controller.session)
        XCTAssertFalse(controller.saved)
        XCTAssertEqual(speech.startCount, 1)
    }

    func testHiddenTelopIsOmittedFromSavedCardsButCaptionStillUpdatesEncyclopedia() async throws {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        var savedSession: RecordingSession?
        controller.start(style: .variety) { savedSession = $0; return true }
        await waitForStart(controller)
        speech.onUpdate?("サウナ", false)
        let card = try XCTUnwrap(controller.activeTelops.first)
        controller.reportTelop(id: card.id)
        XCTAssertTrue(controller.activeTelops.isEmpty)
        controller.stop()
        let session = try XCTUnwrap(savedSession)
        XCTAssertTrue(session.telops.isEmpty)
        XCTAssertEqual(session.segments.map(\.text), ["サウナ"])
        XCTAssertEqual(WordEncyclopedia.usedTerms(in: session).map(\.term), ["サウナ"])
    }

    private func waitForStart(_ controller: RecordingController) async {
        for _ in 0..<100 where controller.state == .preparing { await Task.yield() }
        XCTAssertNotEqual(controller.state, .preparing)
    }

    func testChangingHapticsDuringRecordingDoesNotRestartOrEndCapture() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        controller.start(style: .variety) { _ in true }
        await waitForStart(controller)
        let stopCount = speech.stopCount
        controller.updateHapticsEnabled(true)
        XCTAssertTrue(speech.hapticsEnabled)
        controller.updateHapticsEnabled(false)
        XCTAssertFalse(speech.hapticsEnabled)
        XCTAssertEqual(controller.state, .recording)
        XCTAssertEqual(speech.startCount, 1)
        XCTAssertEqual(speech.stopCount, stopCount)
        controller.stop()
    }

    func testTenMinuteLimitStopsAndSavesIndependentlyOfDisplayPreferences() async {
        var uptime: TimeInterval = 100
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech, uptime: { uptime })
        var saved: RecordingSession?
        controller.start(style: .variety) { saved = $0; return true }
        await waitForStart(controller)
        XCTAssertEqual(controller.remainingSeconds, 600)
        uptime += 599.8
        speech.onUpdate?("サウナの話", false)
        XCTAssertEqual(controller.remainingSeconds, 1)
        XCTAssertEqual(controller.state, .recording)
        uptime += 0.2
        controller.tick()
        XCTAssertEqual(controller.state, .finished)
        XCTAssertEqual(controller.remainingSeconds, 0)
        XCTAssertEqual(saved?.duration, 600)
        XCTAssertEqual(saved?.segments.first?.text, "サウナの話")
        XCTAssertTrue(controller.saved)
    }

    func testKnownWordOptionIsPerRecordingAndSavedTelopsNeverRepeat() async {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        controller.start(style: .variety, includeKnownWords: false, knownTerms: ["サウナ"]) { _ in true }
        await waitForStart(controller)
        speech.onUpdate?("サウナで整った。", false)
        XCTAssertEqual(controller.activeTelops.map(\.term), ["整う"])
        controller.stop()
        controller.start(style: .variety, knownTerms: ["サウナ", "整う"]) { _ in true }
        await waitForStart(controller)
        speech.onUpdate?("サウナで整った。", true)
        for _ in 0..<10 { await Task.yield() }
        speech.onUpdate?("またサウナで整う。", false)
        controller.stop()
        XCTAssertEqual(Set(controller.session?.telops.map(\.term) ?? []), ["サウナ", "整う"])
        XCTAssertEqual(controller.session?.telops.count, 2)
    }

    func testChallengePassAndRoundPauseKeepRecordingAndPreserveOnlyUsedWords() async throws {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        controller.start(style: .variety, challengeEnabled: true) { _ in true }
        await waitForStart(controller)
        let passed = try XCTUnwrap(controller.challenge?.current)
        XCTAssertEqual(speech.startContexts.last, controller.challenge?.targets.map(\.term))
        controller.passChallengeWord()
        XCTAssertNotEqual(controller.challenge?.current?.id, passed.id)
        XCTAssertEqual(controller.challenge?.completed.count, 0)
        XCTAssertEqual(controller.state, .recording)
        XCTAssertEqual(speech.restartCount, 0)

        speech.onUpdate?("", true)
        XCTAssertEqual(speech.restartContexts.last, controller.challenge?.targets.map(\.term))
        XCTAssertFalse(speech.restartContexts.last?.contains(passed.term) ?? true)
        for completed in 1...3 {
            let target = try XCTUnwrap(controller.challenge?.current)
            speech.onUpdate?(target.term, true)
            XCTAssertEqual(speech.restartContexts.last, controller.challenge?.targets.dropFirst(completed).map(\.term))
        }
        XCTAssertTrue(controller.challenge?.isBetweenRounds == true)
        XCTAssertNil(controller.challenge?.current)
        XCTAssertEqual(controller.state, .recording)
        controller.enterBackground()
        XCTAssertEqual(controller.state, .recording)
        controller.continueChallengeRound()
        XCTAssertNotNil(controller.challenge?.current)
        controller.stop()
        XCTAssertEqual(controller.challengeProgress?.completed, 3)
        XCTAssertEqual(controller.challengeProgress?.total, 15)
        XCTAssertEqual(controller.session?.telops.count, 3)
        XCTAssertFalse(controller.session?.telops.contains { $0.term == passed.id } ?? true)
    }

    func testChallengeShowsOnlyPromptedDefinitionsAndStopsAtFifteen() async throws {
        let speech = SpeechStub()
        let controller = RecordingController(speech: speech)
        controller.start(style: .variety, knownTerms: ["サウナ"], challengeEnabled: true) { _ in true }
        await waitForStart(controller)
        XCTAssertFalse(controller.challenge?.targets.contains { $0.id == "サウナ" } ?? true)
        speech.onUpdate?("サウナ", false)
        XCTAssertTrue(controller.activeTelops.isEmpty)
        for _ in 0..<15 {
            controller.continueChallengeRound()
            let target = try XCTUnwrap(controller.challenge?.current)
            speech.onUpdate?(target.term, true)
            for _ in 0..<5 { await Task.yield() }
            XCTAssertEqual(controller.activeTelops.count, 1)
            XCTAssertEqual(controller.activeTelops.first?.term, target.term)
        }
        XCTAssertEqual(controller.challenge?.completed.count, 15)
        XCTAssertNil(controller.challenge?.current)
        XCTAssertEqual(speech.restartContexts.last, [])
        speech.onUpdate?("サウナ", true)
        controller.stop()
        XCTAssertEqual(controller.session?.telops.count, 15)
        XCTAssertEqual(Set(controller.session?.telops.map(\.term) ?? []).count, 15)
        XCTAssertEqual(controller.state, .finished)
    }
}

@MainActor
private final class SpeechStub: SpeechTranscribing {
    var onUpdate: ((String, Bool) -> Void)?
    var onFailure: ((String) -> Void)?
    var hapticsEnabled = false
    var waveformLevels: [Float] = []
    var failAtPermission = false
    var failAtStart = false
    var suspendPermissions = false
    var permissionContinuation: CheckedContinuation<Void, Never>?
    private(set) var startContexts: [[String]] = []
    private(set) var restartContexts: [[String]] = []
    var startCount: Int { startContexts.count }
    var restartCount: Int { restartContexts.count }
    var stopCount = 0

    func requestPermissions() async throws {
        if suspendPermissions {
            await withCheckedContinuation { permissionContinuation = $0 }
        }
        if failAtPermission { throw SpeechTranscriber.Failure.speechPermission }
    }

    func start(contextualStrings: [String]) throws {
        if failAtStart { throw SpeechTranscriber.Failure.microphoneUnavailable }
        startContexts.append(contextualStrings)
    }

    func stop() { stopCount += 1 }

    func restartRecognition(contextualStrings: [String]) throws {
        restartContexts.append(contextualStrings)
    }
}
