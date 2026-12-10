import SwiftUI
import CoreMotion
import QuartzCore

/// Ephemeral display motion only. Sensor samples are never saved or transmitted.
@MainActor
final class HomeWaterMotion: ObservableObject {
    @Published private(set) var tilt = CGSize.zero
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var isRunning = false
    private let manager = CMMotionManager()
    private var timer: Timer?
    private var startedAt: CFTimeInterval = 0
    private var baseline: (x: Double, y: Double)?

    func setActive(_ active: Bool) {
        guard active != isRunning else { return }
        if active {
            baseline = nil
            tilt = .zero
            elapsed = 0
            startedAt = CACurrentMediaTime()
            isRunning = true
            if manager.isDeviceMotionAvailable {
                manager.deviceMotionUpdateInterval = 1.0 / 20.0
                manager.startDeviceMotionUpdates()
            }
            let timer = Timer(timeInterval: 1.0 / 20.0, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.tick() }
            }
            self.timer = timer
            RunLoop.main.add(timer, forMode: .common)
        } else {
            timer?.invalidate()
            timer = nil
            manager.stopDeviceMotionUpdates()
            baseline = nil
            isRunning = false
            tilt = .zero
            elapsed = 0
        }
    }

    private func tick() {
        elapsed = CACurrentMediaTime() - startedAt
        guard let gravity = manager.deviceMotion?.gravity,
              gravity.x.isFinite, gravity.y.isFinite else { return }
        if baseline == nil { baseline = (gravity.x, gravity.y) }
        guard let baseline else { return }
        // ±4 points at most; roughly two seconds of lag absorbs abrupt hand movement.
        let targetX = max(-4, min(4, (gravity.x - baseline.x) * 9))
        let targetY = max(-4, min(4, (gravity.y - baseline.y) * 9))
        tilt.width += (targetX - tilt.width) * 0.025
        tilt.height += (targetY - tilt.height) * 0.025
    }
}

/// A damped upward impulse: rises after a swipe, then slowly settles down again.
struct HomeFloatImpulse {
    private(set) var startedAt: TimeInterval?
    private(set) var amplitude: Double = 0
    private var inheritedOffset: Double = 0

    mutating func lift(at time: TimeInterval, distance: Double) {
        guard time.isFinite, distance.isFinite, distance >= 18 else { return }
        inheritedOffset = displacement(at: time)
        startedAt = time
        amplitude = min(11, 6 + distance / 35)
    }

    func displacement(at time: TimeInterval) -> Double {
        guard let startedAt, time.isFinite else { return 0 }
        let u = max(0, time - startedAt) / 2.8
        guard u < 30 else { return 0 }
        return max(-11, min(0, inheritedOffset * exp(-u) - amplitude * u * exp(1 - u)))
    }
}

private struct WaterFloatSwipesEnabled: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var waterFloatSwipesEnabled: Bool {
        get { self[WaterFloatSwipesEnabled.self] }
        set { self[WaterFloatSwipesEnabled.self] = newValue }
    }
}

private struct WaterFloat: ViewModifier {
    @ObservedObject var motion: HomeWaterMotion
    @Environment(\.waterFloatSwipesEnabled) private var swipesEnabled
    @State private var impulse = HomeFloatImpulse()
    let layer: Double

    func body(content: Content) -> some View {
        let t = motion.elapsed
        let fade = min(1, t / 3)
        let x = sin(t * .pi * 2 / (26 + layer) + layer) * 1.1 * fade
        // Gravity has a gentle downward bias, with a bounded resting depth.
        let settling = 4 * (1 - exp(-t / (11 + layer)))
        let depth = 0.65 + layer * 0.06
        let y = min(6, max(-7, settling + motion.tilt.height * depth * 0.5 + impulse.displacement(at: t)))
        content
            .offset(x: motion.isRunning ? motion.tilt.width * depth + x : 0,
                    y: motion.isRunning ? y : 0)
            .rotationEffect(.degrees(motion.isRunning ? sin(t * .pi * 2 / 34 + layer) * 0.12 * fade : 0))
            .highPriorityGesture(
                DragGesture(minimumDistance: 18)
                    .onEnded { value in
                        guard value.translation.height < -18,
                              abs(value.translation.height) > abs(value.translation.width) else { return }
                        impulse.lift(at: motion.elapsed, distance: -value.translation.height)
                    },
                including: motion.isRunning && swipesEnabled ? .all : .none
            )
            .onChange(of: motion.isRunning) { _, _ in impulse = HomeFloatImpulse() }
    }
}

extension View {
    func waterFloat(_ motion: HomeWaterMotion, layer: Double) -> some View {
        modifier(WaterFloat(motion: motion, layer: layer))
    }
}
