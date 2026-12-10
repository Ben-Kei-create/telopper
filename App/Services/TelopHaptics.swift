import AVFoundation
import CoreHaptics
import Foundation
import UIKit
import Combine

enum TelopHapticCue: Equatable {
    case word
    case flow(Int)
    case success

    var duration: Double {
        switch self {
        case .word: return 0.09
        case .flow(let count): return min(0.48, 0.18 + Double(max(2, count)) * 0.05)
        case .success: return 0.62
        }
    }
}

/// Identity-based, word-independent sequencing. Re-rendered or expired cards never buzz again.
struct TelopHapticSequence {
    private var seen: Set<UUID> = []
    private var lastTime: TimeInterval?
    private var streak = 0

    mutating func receive(ids: [UUID], at time: TimeInterval, enabled: Bool) -> TelopHapticCue? {
        let fresh = Set(ids).subtracting(seen)
        seen.formUnion(ids)
        guard enabled, time.isFinite, !fresh.isEmpty else {
            if !enabled { lastTime = nil; streak = 0 }
            return nil
        }
        if let lastTime, time >= lastTime, time - lastTime <= 2.5 { streak += fresh.count }
        else { streak = fresh.count }
        lastTime = time
        return streak > 1 ? .flow(min(6, streak)) : .word
    }
}

@MainActor
final class TelopHaptics: ObservableObject {
    private var engine: CHHapticEngine?
    private var player: (any CHHapticPatternPlayer)?
    private var engineID: UUID?

    func play(_ cue: TelopHapticCue, enabled: Bool) {
        guard enabled, UIApplication.shared.applicationState == .active else { return }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            if cue == .success { UINotificationFeedbackGenerator().notificationOccurred(.success) }
            else { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.55) }
            return
        }
        do {
            if engine == nil {
                let next = try CHHapticEngine(audioSession: AVAudioSession.sharedInstance())
                next.playsHapticsOnly = true
                next.isAutoShutdownEnabled = true
                let identity = UUID()
                engineID = identity
                next.resetHandler = { [weak self] in Task { @MainActor in
                    guard let self, self.engineID == identity else { return }
                    self.clear()
                } }
                next.stoppedHandler = { [weak self] _ in Task { @MainActor in
                    guard let self, self.engineID == identity else { return }
                    self.player = nil
                } }
                engine = next
            }
            guard let engine else { return }
            try engine.start()
            try? player?.stop(atTime: CHHapticTimeImmediate)
            player = try engine.makePlayer(with: Self.pattern(cue))
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            stop()
            UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.5)
        }
    }

    func stop() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        engine?.stop(completionHandler: nil)
        clear()
    }

    private func clear() { player = nil; engine = nil; engineID = nil }

    static func pattern(_ cue: TelopHapticCue) throws -> CHHapticPattern {
        func tap(_ time: Double, _ intensity: Float, _ sharpness: Float) -> CHHapticEvent {
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: intensity),
                .init(parameterID: .hapticSharpness, value: sharpness)
            ], relativeTime: time)
        }
        var events: [CHHapticEvent]
        var curves: [CHHapticParameterCurve] = []
        switch cue {
        case .word:
            events = [tap(0, 0.48, 0.25), tap(0.065, 0.20, 0.12)]
        case .flow:
            let duration = cue.duration
            events = [tap(0, 0.55, 0.25), CHHapticEvent(eventType: .hapticContinuous, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.42),
                .init(parameterID: .hapticSharpness, value: 0.15)
            ], relativeTime: 0.025, duration: duration)]
            curves = [CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
                .init(relativeTime: 0, value: 0.2), .init(relativeTime: 0.07, value: 1),
                .init(relativeTime: duration * 0.65, value: 0.7), .init(relativeTime: duration + 0.025, value: 0)
            ], relativeTime: 0)]
        case .success:
            events = [tap(0, 0.35, 0.15), tap(0.12, 0.5, 0.3), tap(0.27, 0.7, 0.45),
                      CHHapticEvent(eventType: .hapticContinuous, parameters: [
                        .init(parameterID: .hapticIntensity, value: 0.25),
                        .init(parameterID: .hapticSharpness, value: 0.1)
                      ], relativeTime: 0.3, duration: 0.24), tap(0.58, 0.25, 0.1)]
        }
        return try CHHapticPattern(events: events, parameterCurves: curves)
    }
}
