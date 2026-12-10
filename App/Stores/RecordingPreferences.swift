import Foundation
import Combine

struct RecordingSettings: Codable, Equatable {
    var hapticsEnabled = false
    var resultHapticsEnabled = true
    var showRemainingTime = true
    var includeKnownWords = true
    var challengeEnabled = false
    var resultVibration: Bool { hapticsEnabled && resultHapticsEnabled }
}

@MainActor
final class RecordingPreferences: ObservableObject {
    @Published var current: RecordingSettings
    private let defaults: UserDefaults
    private var pendingNextSession: RecordingSettings?
    private static let key = "recordingSettings.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        current = Self.load(defaults)
    }

    func beginSession() {
        current = pendingNextSession ?? Self.load(defaults)
        pendingNextSession = nil
    }

    func endSession() { current = Self.load(defaults) }

    func apply(_ settings: RecordingSettings, saveForFuture: Bool, reserveForNextSession: Bool = false) {
        current = settings
        if !saveForFuture && reserveForNextSession { pendingNextSession = settings }
        if saveForFuture { pendingNextSession = nil }
        if saveForFuture, let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: Self.key)
        }
    }

    private static func load(_ defaults: UserDefaults) -> RecordingSettings {
        if let data = defaults.data(forKey: key), let saved = try? JSONDecoder().decode(RecordingSettings.self, from: data) {
            return saved
        }
        var initial = RecordingSettings()
        // Respect explicitly stored legacy choices; a fresh install remains silent.
        initial.hapticsEnabled = defaults.bool(forKey: "telopHapticsEnabled")
        if defaults.object(forKey: "resultHapticsEnabled") != nil { initial.resultHapticsEnabled = defaults.bool(forKey: "resultHapticsEnabled") }
        for (key, path) in [("showRemainingTime", \RecordingSettings.showRemainingTime), ("includeKnownWords", \RecordingSettings.includeKnownWords), ("challengeEnabled", \RecordingSettings.challengeEnabled)] where defaults.object(forKey: key) != nil {
            initial[keyPath: path] = defaults.bool(forKey: key)
        }
        return initial
    }
}
