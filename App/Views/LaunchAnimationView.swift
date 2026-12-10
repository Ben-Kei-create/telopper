import SwiftUI

/// This view owns only the launch presentation. It never starts recording or requests permission.
struct AppEntryView: View {
    @State private var showingLaunch = Self.shouldShowLaunch

    var body: some View {
        Group {
            if showingLaunch {
                LaunchAnimationView {
                    showingLaunch = false
                }
            } else {
                HomeView()
            }
        }
    }

    private static var shouldShowLaunch: Bool {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        return !args.contains("-SCREENSHOT_MODE") || args.contains("-TELOPPER_LAUNCH_PREVIEW")
        #else
        return true
        #endif
    }
}

struct LaunchAnimationView: View {
    let onComplete: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var frame = 0

    private static let framesPerSecond = 12.0
    private static let duration = 2.2
    private static let finalFrame = 26
    private let words = ["ことば", "ひとこと", "なるほど", "ひらめき", "おしゃべり", "そうなんだ", "発見", "テロップ"]
    private let widths = [0.84, 0.73, 0.89, 0.78, 0.86, 0.75, 0.82, 0.88]
    private let angles = [-3.0, 2.0, -1.5, 3.0, -2.5, 1.5, -2.0, 2.5]

    private var previewFrame: Int? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-SCREENSHOT_MODE"), args.contains("-TELOPPER_LAUNCH_PREVIEW"),
              let value = args.first(where: { $0.hasPrefix("-TELOPPER_LAUNCH_FRAME=") })?.split(separator: "=").last,
              let number = Int(value) else { return nil }
        return min(max(number, 0), Self.finalFrame)
        #else
        return nil
        #endif
    }

    var body: some View {
        Button(action: onComplete) {
            GeometryReader { geometry in
                let size = geometry.size
                let scale = min(1, min(size.width / 390, size.height / 700))
                let canvasWidth = min(size.width - 24, 390 * scale)
                let displayedFrame = reduceMotion ? Self.finalFrame : (previewFrame ?? frame)
                let baseY = size.height * 0.67 + 48 * scale
                ZStack {
                    Color("LaunchBackground")
                    ForEach(words.indices, id: \.self) { index in
                        let phase = displayedFrame - index * 2
                        let direction = index.isMultiple(of: 2) ? -1.0 : 1.0
                        let x = landingOffset(phase: phase, distance: size.width * 1.15, direction: direction)
                        if phase >= 0 {
                            plate(index: index, scale: scale)
                                .frame(width: canvasWidth * widths[index], height: 56 * scale)
                                .rotationEffect(.degrees(angles[index] + (phase < 3 ? direction * 3 : 0)))
                                .position(x: size.width / 2 + x + direction * 10 * scale,
                                          y: baseY - Double(index) * 34 * scale + (phase == 3 ? 3 * scale : 0))
                        }
                    }
                    if displayedFrame >= 18 {
                        Text("テロッパー")
                            .font(TVTheme.displayFont(42 * scale, relativeTo: .largeTitle))
                            .foregroundStyle(TVTheme.ink)
                            .lineLimit(1).minimumScaleFactor(0.5)
                            .padding(.horizontal, 22 * scale)
                            .frame(width: canvasWidth * 0.94, height: 86 * scale)
                            .background(TVTheme.lime, in: RoundedRectangle(cornerRadius: 12 * scale))
                            .overlay(RoundedRectangle(cornerRadius: 12 * scale).stroke(TVTheme.ink, lineWidth: 2))
                            .rotationEffect(.degrees(-2))
                            .position(x: size.width / 2,
                                      y: baseY - 8 * 34 * scale + titleOffset(frame: displayedFrame) * scale)
                    }
                }
                .frame(width: size.width, height: size.height)
                .clipped()
                .accessibilityHidden(true)
            }
            .overlay(alignment: .bottom) {
                Text("タップでスキップ")
                    .font(TVTheme.font(11, relativeTo: .caption))
                    .foregroundStyle(TVTheme.secondary)
                    .padding(.bottom, 20)
                    .accessibilityHidden(true)
            }
            .background(Color("LaunchBackground").ignoresSafeArea())
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("テロッパーを開く")
        .accessibilityHint("起動アニメーションをスキップします")
        .transaction { $0.animation = nil }
        .task(id: reduceMotion) {
            guard previewFrame == nil else { return }
            do {
                if reduceMotion {
                    try await Task.sleep(for: .milliseconds(250))
                } else {
                    let clock = ContinuousClock()
                    let start = clock.now
                    while !Task.isCancelled {
                        let elapsed = start.duration(to: clock.now).components
                        let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
                        if seconds >= Self.duration { break }
                        frame = min(Self.finalFrame, Int(seconds * Self.framesPerSecond))
                        try await Task.sleep(for: .milliseconds(83))
                    }
                }
                guard !Task.isCancelled else { return }
                onComplete()
            } catch {
                // SwiftUI cancels this task when skipping or leaving the launch view.
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { onComplete() }
        }
    }

    private func landingOffset(phase: Int, distance: Double, direction: Double) -> Double {
        switch phase {
        case ...0: return direction * distance
        case 1: return direction * distance * 0.35
        case 2: return direction * distance * 0.08
        case 3: return -direction * 5
        default: return 0
        }
    }

    private func titleOffset(frame: Int) -> Double {
        switch frame {
        case 18: return -44
        case 19: return -14
        case 20: return 4
        default: return 0
        }
    }

    private func plate(index: Int, scale: Double) -> some View {
        let strong = index == 3 || index == 5
        let fill = index == 3 ? TVTheme.pink : index == 5 ? TVTheme.cyan : index.isMultiple(of: 3) ? TVTheme.lime : TVTheme.panel
        return HStack(spacing: 10 * scale) {
            Text("※").font(TVTheme.displayFont(30 * scale, relativeTo: .title))
            Text(words[index]).font(TVTheme.displayFont(23 * scale, relativeTo: .title2))
                .lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 0)
        }
        .foregroundStyle(strong ? Color.white : TVTheme.ink)
        .padding(.horizontal, 18 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(fill, in: RoundedRectangle(cornerRadius: 9 * scale))
        .overlay(RoundedRectangle(cornerRadius: 9 * scale).stroke(TVTheme.ink, lineWidth: 1.5))
    }
}
