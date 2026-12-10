import AVFoundation
import Combine
import Foundation
import TelopperCore
import UIKit

enum RecordingState: Equatable {
    case idle, preparing, recording, finished, failed
}

/// Owns one consented session. The live meter is separate from the saved transcript.
@MainActor
final class RecordingController: ObservableObject {
    @Published private(set) var state: RecordingState = .idle
    @Published private(set) var liveCaption = ""
    @Published private(set) var activeTelops: [TelopEvent] = []
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var errorMessage: String?
    @Published private(set) var isDemo = false
    @Published private(set) var segments: [TranscriptSegment] = []
    @Published private(set) var session: RecordingSession?
    @Published private(set) var saved = false
    @Published private(set) var challenge: WordChallenge?
    @Published private(set) var knownTermsAtStart: Set<String> = []

    var challengeProgress: RecordingChallengeProgress? {
        challenge.map(RecordingChallengeProgress.init) ?? recoveredChallenge
    }

    static let maximumDuration = RecordingSession.maximumDuration

    var remainingSeconds: Int { max(0, Int(ceil(Self.maximumDuration - elapsed))) }

    var telopCount: Int {
        scheduler.events.count
    }

    var waveformLevels: [Float] { speech.waveformLevels }

    private var challengeRecognitionHints: [String] {
        guard let challenge else { return [] }
        // Include upcoming prompts so moving to the next word does not interrupt the live request.
        return challenge.targets.dropFirst(challenge.completed.count).map(\.term)
    }

    private let speech: any SpeechTranscribing
    private let uptime: () -> TimeInterval
    private var persist: ((RecordingSession) -> Bool)?
    private var persistDraft: ((RecordingDraft) -> Void)?
    private var recoveredChallenge: RecordingChallengeProgress?
    private var lastCheckpoint: TimeInterval = 0
    private var scheduler = TelopScheduler()
    private var style: ProgramStyle = .information
    private var startedAt: Date?
    private var startedUptime: TimeInterval = 0
    private var segmentStart: TimeInterval = 0
    private var partialText = ""
    private var timer: Timer?
    private var startTask: Task<Void, Never>?
    private var runID = UUID()
    private var observers: [NSObjectProtocol] = []
    private var demoIndex = 0
    private var previousIdleTimerDisabled: Bool?

    private let demoLines: [(TimeInterval, String)] = [
        (1, "週末はサウナで整うのが楽しみ。"),
        (5, "この写真、なんだかエモいね。"),
        (10, "移動時間も楽しめるとタイパがいい。"),
        (15, "さっきの話が伏線だったんだ！")
    ]

    init(speech: (any SpeechTranscribing)? = nil,
         uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.speech = speech ?? SpeechTranscriber()
        self.uptime = uptime
        self.speech.onUpdate = { [weak self] text, isFinal in
            self?.receive(text: text, isFinal: isFinal)
        }
        self.speech.onFailure = { [weak self] message in
            self?.fail(message)
        }
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.enterBackground() }
        })
        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard rawType == AVAudioSession.InterruptionType.began.rawValue else { return }
            Task { @MainActor [weak self] in
                guard let self, self.state == .recording, !self.isDemo else { return }
                self.fail("通話などでマイクが中断されました。ここまでの字幕を残して収録を終了しました。")
            }
        })
        observers.append(center.addObserver(
            forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let rawReason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            guard rawReason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else { return }
            Task { @MainActor [weak self] in
                guard let self, self.state == .recording, !self.isDemo else { return }
                self.fail("マイクの接続が変わりました。ここまでの字幕を残して収録を終了しました。")
            }
        })
    }

    deinit {
        timer?.invalidate()
        startTask?.cancel()
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
    }

    func start(style: ProgramStyle, hapticsEnabled: Bool = false,
               includeKnownWords: Bool = true, knownTerms: Set<String> = [], challengeEnabled: Bool = false,
               persistDraft: ((RecordingDraft) -> Void)? = nil,
               catalog: GlossaryCatalog = .init(),
               persist: @escaping (RecordingSession) -> Bool) {
        guard state != .preparing, state != .recording else { return }
        reset(style: style, demo: false)
        knownTermsAtStart = knownTerms
        scheduler = TelopScheduler(catalog: catalog, excludedTerms: includeKnownWords ? [] : knownTerms)
        if challengeEnabled {
            challenge = WordChallenge(terms: GlossaryCatalog.defaultTerms.shuffled(), knownTerms: knownTerms)
            scheduler = TelopScheduler()
        }
        self.persist = persist
        self.persistDraft = persistDraft
        speech.hapticsEnabled = hapticsEnabled
        state = .preparing
        let currentRun = runID
        startTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await self.speech.requestPermissions()
                guard !Task.isCancelled, self.runID == currentRun, self.state == .preparing else { return }
                guard UIApplication.shared.applicationState != .background else {
                    self.stop()
                    return
                }
                try self.speech.start(contextualStrings: self.challengeRecognitionHints)
                self.beginClock()
                self.state = .recording
                self.checkpoint()
                self.startTimer()
            } catch {
                guard !Task.isCancelled, self.runID == currentRun else { return }
                self.fail(error.localizedDescription)
            }
        }
    }

    func restore(_ draft: RecordingDraft, persist: @escaping (RecordingSession) -> Bool) {
        guard state == .idle else { return }
        session = draft.session
        knownTermsAtStart = draft.knownTerms
        recoveredChallenge = draft.challenge
        self.persist = persist
        saved = persist(draft.session)
        state = .finished
    }

    func enterBackground() {
        if state == .preparing || isDemo {
            stop()
        } else if state == .recording {
            updateElapsed()
            checkpoint()
        }
    }

    /// Plays synthetic text through the exact same scheduler without accessing the microphone.
    func startDemo(style: ProgramStyle, challengeEnabled: Bool = false) {
        guard state != .preparing, state != .recording else { return }
        reset(style: style, demo: true)
        if challengeEnabled { challenge = WordChallenge(terms: GlossaryCatalog.defaultTerms, knownTerms: []) }
        beginClock()
        state = .recording
        startTimer()
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SCREENSHOT_MODE"),
           ProcessInfo.processInfo.arguments.contains("-TELOPPER_CHALLENGE_ROUND") {
            for _ in 0..<3 {
                if let target = challenge?.current { receive(text: target.term, isFinal: true) }
            }
            demoIndex = demoLines.count
        }
        #endif
    }

    func stop() {
        guard state == .preparing || state == .recording else { return }
        finish(finalState: .finished)
    }

    /// A local hide action, not a report sent to a server. Hide the term for this session.
    func reportTelop(id: UUID) {
        scheduler.hideTerm(eventID: id)
        refreshTelops()
        checkpoint()
    }

    func retrySave() {
        guard state == .finished || state == .failed, !saved, let session else { return }
        saved = persist?(session) ?? false
    }

    func updateHapticsEnabled(_ enabled: Bool) {
        speech.hapticsEnabled = enabled
    }

    func passChallengeWord() {
        guard state == .recording, var challenge else { return }
        _ = challenge.pass(in: partialText)
        self.challenge = challenge
        checkpoint()
    }

    func continueChallengeRound() {
        guard state == .recording, var challenge else { return }
        challenge.continueRound(in: partialText)
        self.challenge = challenge
        checkpoint()
    }

    private func reset(style: ProgramStyle, demo: Bool) {
        runID = UUID()
        startTask?.cancel()
        timer?.invalidate()
        timer = nil
        speech.stop()
        self.style = style
        isDemo = demo
        scheduler = TelopScheduler()
        startedAt = nil
        startedUptime = 0
        elapsed = 0
        segmentStart = 0
        partialText = ""
        liveCaption = ""
        segments = []
        activeTelops = []
        errorMessage = nil
        session = nil
        challenge = nil
        knownTermsAtStart = []
        saved = false
        persist = nil
        persistDraft = nil
        recoveredChallenge = nil
        lastCheckpoint = 0
        demoIndex = 0
    }

    private func beginClock() {
        startedAt = Date()
        startedUptime = uptime()
        previousIdleTimerDisabled = UIApplication.shared.isIdleTimerDisabled
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func startTimer() {
        timer?.invalidate()
        let sessionTimer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
        timer = sessionTimer
        RunLoop.main.add(sessionTimer, forMode: .common)
    }

    private func updateElapsed() {
        guard startedAt != nil else { return }
        elapsed = min(Self.maximumDuration, max(0, uptime() - startedUptime))
    }

    func tick() {
        guard state == .recording else { return }
        updateElapsed()
        if elapsed >= Self.maximumDuration {
            stop()
            return
        }
        if isDemo {
            if demoIndex < demoLines.count, elapsed >= demoLines[demoIndex].0 {
                let line = demoLines[demoIndex].1
                demoIndex += 1
                receive(text: line, isFinal: true)
            }
            if elapsed >= 22 { stop() }
        } else if elapsed - segmentStart >= 45 {
            // Speech recognition tasks may be time-limited. Preserve the latest hypothesis
            // before opening a fresh in-memory task; never append every partial result.
            commitPartial()
            restartRecognition()
        }
        if elapsed - lastCheckpoint >= 3 { checkpoint() }
        refreshTelops()
    }

    private func receive(text: String, isFinal: Bool) {
        guard state == .recording else { return }
        updateElapsed()
        partialText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        liveCaption = partialText
        if var challenge {
            if let word = challenge.recognize(in: partialText) {
                scheduler.clearDisplay()
                _ = scheduler.processRecognizedTerm(id: word.id, at: elapsed)
            }
            self.challenge = challenge
        } else {
            _ = scheduler.process(text: partialText, at: elapsed)
        }
        refreshTelops()
        if isFinal {
            commitPartial()
            if !isDemo { restartRecognition() }
        }
    }

    private func commitPartial() {
        let text = partialText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            segments.append(TranscriptSegment(text: text, startTime: segmentStart, endTime: elapsed))
        }
        partialText = ""
        challenge?.beginNewHypothesis()
        segmentStart = elapsed
        // A finalized phrase is no longer the active recognition hypothesis.
        _ = scheduler.process(text: "", at: elapsed)
    }

    private func restartRecognition() {
        do {
            try speech.restartRecognition(contextualStrings: challengeRecognitionHints)
        } catch {
            fail(error.localizedDescription)
        }
    }

    private func checkpoint() {
        guard state == .recording, let persistDraft, let snapshot = recordingSnapshot() else { return }
        persistDraft(RecordingDraft(session: snapshot, knownTerms: knownTermsAtStart, challenge: challengeProgress))
        lastCheckpoint = elapsed
    }

    private func recordingSnapshot() -> RecordingSession? {
        guard let startedAt, !isDemo else { return nil }
        var captions = segments
        if !partialText.isEmpty {
            captions.append(TranscriptSegment(text: partialText, startTime: segmentStart, endTime: elapsed))
        }
        return RecordingSession(id: runID, startedAt: startedAt, endedAt: startedAt.addingTimeInterval(elapsed),
                                style: style, segments: captions, telops: scheduler.events)
    }

    private func refreshTelops() {
        activeTelops = scheduler.activeEvents(at: elapsed)
    }

    private func fail(_ message: String) {
        guard state == .preparing || state == .recording else { return }
        errorMessage = message
        finish(finalState: .failed)
    }

    private func finish(finalState: RecordingState) {
        updateElapsed()
        commitPartial()
        checkpoint()
        session = recordingSnapshot()
        runID = UUID()
        startTask?.cancel()
        startTask = nil
        timer?.invalidate()
        timer = nil
        speech.stop()
        activeTelops = []
        if let previousIdleTimerDisabled {
            UIApplication.shared.isIdleTimerDisabled = previousIdleTimerDisabled
            self.previousIdleTimerDisabled = nil
        }
        // Final persistence must not depend on SwiftUI observing the terminal state.
        if let session { saved = persist?(session) ?? false }
        state = finalState
    }
}
