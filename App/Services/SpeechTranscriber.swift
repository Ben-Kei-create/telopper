@preconcurrency import AVFoundation
import Foundation
@preconcurrency import Speech

/// Captures Japanese speech in memory. It never writes audio or permits server recognition.
@MainActor
protocol SpeechTranscribing: AnyObject {
    var onUpdate: ((String, Bool) -> Void)? { get set }
    var onFailure: ((String) -> Void)? { get set }
    var hapticsEnabled: Bool { get set }
    var waveformLevels: [Float] { get }
    func requestPermissions() async throws
    func start(contextualStrings: [String]) throws
    func restartRecognition(contextualStrings: [String]) throws
    func stop()
}

@MainActor
final class SpeechTranscriber: SpeechTranscribing {
    enum Failure: LocalizedError {
        case speechPermission
        case microphonePermission
        case onDeviceUnavailable
        case recognizerUnavailable
        case microphoneUnavailable

        var errorDescription: String? {
            switch self {
            case .speechPermission:
                return "音声認識が許可されていません。設定でテロッパーの音声認識を許可してください。"
            case .microphonePermission:
                return "マイクが許可されていません。設定でテロッパーのマイクを許可してください。"
            case .onDeviceUnavailable:
                return "この端末では日本語の端末内認識を使えません。日本語の音声認識に対応する実機でお試しください。音声をサーバーへ送ることはありません。"
            case .recognizerUnavailable:
                return "日本語の音声認識を開始できません。少し待ってから収録し直してください。"
            case .microphoneUnavailable:
                return "マイクを使えません。ほかの通話や録音を終了し、接続している機器を確認してください。"
            }
        }
    }

    var onUpdate: ((String, Bool) -> Void)?
    var onFailure: ((String) -> Void)?
    var hapticsEnabled = false {
        didSet {
            guard engine != nil else { return }
            try? AVAudioSession.sharedInstance().setAllowHapticsAndSystemSoundsDuringRecording(hapticsEnabled)
        }
    }

    private var engine: AVAudioEngine?
    private let inputRequest = SpeechInputRequest()
    private var recognitionTask: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var hasInputTap = false
    private var generation = UUID()

    var waveformLevels: [Float] { inputRequest.waveformLevels }

    deinit {
        // The view also stops explicitly on dismissal; release capture if its owner disappears.
        engine?.stop()
        if hasInputTap { engine?.inputNode.removeTap(onBus: 0) }
        inputRequest.replace(with: nil)
        recognitionTask?.cancel()
    }

    func requestPermissions() async throws {
        let speechStatus: SFSpeechRecognizerAuthorizationStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else { throw Failure.speechPermission }

        let microphoneAllowed: Bool = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        guard microphoneAllowed else { throw Failure.microphonePermission }
    }

    func start(contextualStrings: [String]) throws {
        stop()
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else {
            throw Failure.speechPermission
        }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP")),
              recognizer.supportsOnDeviceRecognition else {
            throw Failure.onDeviceUnavailable
        }
        guard recognizer.isAvailable else { throw Failure.recognizerUnavailable }
        self.recognizer = recognizer

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.playAndRecord, mode: .measurement,
                                         options: [.mixWithOthers, .defaultToSpeaker])
            // Keep recognition available even if the device cannot allow haptics during capture.
            try? audioSession.setAllowHapticsAndSystemSoundsDuringRecording(hapticsEnabled)
            try audioSession.setActive(true)

            let audioEngine = AVAudioEngine()
            engine = audioEngine
            let input = audioEngine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { throw Failure.microphoneUnavailable }
            try restartRecognition(contextualStrings: contextualStrings)
            input.installTap(onBus: 0, bufferSize: 1_024, format: format) { @Sendable [inputRequest] buffer, _ in
                inputRequest.append(buffer)
            }
            hasInputTap = true
            audioEngine.prepare()
            try audioEngine.start()
        } catch {
            stop()
            throw error
        }
    }

    /// Keep the input engine and audio session active between recognition tasks, including in background.
    func restartRecognition(contextualStrings: [String]) throws {
        guard let recognizer, recognizer.isAvailable else { throw Failure.recognizerUnavailable }
        endRecognition()

        let bufferRequest = SFSpeechAudioBufferRecognitionRequest()
        bufferRequest.shouldReportPartialResults = true
        bufferRequest.requiresOnDeviceRecognition = true
        bufferRequest.taskHint = .dictation
        bufferRequest.contextualStrings = contextualStrings
        inputRequest.replace(with: bufferRequest)
        let currentGeneration = generation
        recognitionTask = recognizer.recognitionTask(with: bufferRequest) { @Sendable [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let failed = error != nil
            Task { @MainActor [weak self] in
                guard let self, self.generation == currentGeneration else { return }
                if let text { self.onUpdate?(text, isFinal) }
                if failed && !isFinal {
                    self.onFailure?("音声認識が中断されました。ここまでの字幕を残して収録を終了しました。もう一度お試しください。")
                }
            }
        }
    }

    private func endRecognition() {
        generation = UUID()
        inputRequest.replace(with: nil)
        recognitionTask?.cancel()
        recognitionTask = nil
    }

    func stop() {
        engine?.stop()
        if hasInputTap {
            engine?.inputNode.removeTap(onBus: 0)
            hasInputTap = false
        }
        endRecognition()
        inputRequest.clearWaveform()
        recognizer = nil
        engine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

/// Serializes tap delivery with request swaps. The input tap stays installed throughout a recording.
private final class SpeechInputRequest: @unchecked Sendable {
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var waveform = Array(repeating: Float.zero, count: 32)

    var waveformLevels: [Float] { lock.withLock { waveform } }

    func append(_ buffer: AVAudioPCMBuffer) {
        let level = waveformLevel(of: buffer)
        lock.withLock {
            guard let request else { return }
            request.append(buffer)
            waveform.removeFirst()
            waveform.append(level)
        }
    }

    func clearWaveform() {
        lock.withLock { waveform = Array(repeating: 0, count: waveform.count) }
    }

    private func waveformLevel(of buffer: AVAudioPCMBuffer) -> Float {
        let frames = Int(buffer.frameLength)
        guard frames > 0, let samples = buffer.floatChannelData?[0] else { return 0 }
        // Average the energy of the input, retaining only one display level per buffer.
        let sampleStep = 4
        let channelStride = buffer.stride
        var energy: Float = 0
        for frame in stride(from: 0, to: frames, by: sampleStep) {
            let sample = samples[frame * channelStride]
            energy += sample * sample
        }
        let meanSquare = energy / Float((frames - 1) / sampleStep + 1)
        let decibels = 10 * log10(max(meanSquare, 0.000001))
        return min(1, max(0, (decibels + 54) / 42))
    }

    func replace(with next: SFSpeechAudioBufferRecognitionRequest?) {
        let previous = lock.withLock {
            let previous = request
            request = next
            return previous
        }
        previous?.endAudio()
    }
}
