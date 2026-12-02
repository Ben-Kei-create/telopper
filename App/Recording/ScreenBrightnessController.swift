import Combine
import UIKit

@MainActor
final class ScreenBrightnessController: ObservableObject {
    @Published private(set) var value: Double = 0.5
    private var original: Double?
    private let read: @MainActor () -> Double
    private let write: @MainActor (Double) -> Void

    init(read: (@MainActor () -> Double)? = nil, write: (@MainActor (Double) -> Void)? = nil) {
        self.read = read ?? { Double(UIScreen.main.brightness) }
        self.write = write ?? { UIScreen.main.brightness = CGFloat($0) }
    }

    func begin() {
        guard original == nil else { return }
        let current = read()
        guard current.isFinite else { return }
        original = current
        value = min(1, max(0, current))
    }

    func set(_ value: Double) {
        guard original != nil, value.isFinite else { return }
        self.value = min(1, max(0, value))
        write(self.value)
    }

    func restore() {
        guard let original else { return }
        write(original)
        self.original = nil
    }
}
