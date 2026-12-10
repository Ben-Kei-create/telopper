import SwiftUI
import TelopperCore

enum TVTheme {
    static let background = Color(red: 0.94, green: 0.90, blue: 1.0)
    static let panel = Color(red: 1.0, green: 0.985, blue: 0.96)
    static let ink = Color(red: 0.20, green: 0.06, blue: 0.30)
    static let lime = Color(red: 0.98, green: 0.92, blue: 0.20)
    static let cyan = Color(red: 0.02, green: 0.43, blue: 0.47)
    static let pink = Color(red: 0.77, green: 0.07, blue: 0.34)
    static let secondary = Color(red: 0.40, green: 0.32, blue: 0.47)

    static func font(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("NotoSansJP-Regular", size: size, relativeTo: style)
    }

    static func number(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Inter-Regular", size: size, relativeTo: style).monospacedDigit()
    }

    static func displayFont(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("NotoSansJP-Black", size: size, relativeTo: style)
    }

    static func accent(for style: ProgramStyle) -> Color {
        style == .variety ? pink : cyan
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let value = max(0, Int(seconds))
        return String(format: "%02d:%02d", value / 60, value % 60)
    }
}

struct TVIllustration: View {
    let name: String

    init(_ name: String) { self.name = name }

    var body: some View {
        Image(name)
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

extension ConversationAxis {
    var illustrationName: String { "word_trait_\(rawValue)" }
}

extension VocabularyStamp {
    var illustrationName: String {
        switch self {
        case .starting: return "stamp_starting"
        case .firstWord: return "stamp_first_word"
        case .sprout: return "stamp_sprout"
        case .collector: return "stamp_collector"
        case .explorer: return "stamp_explorer"
        case .storyteller: return "stamp_storyteller"
        case .author: return "stamp_author"
        case .ogai: return "stamp_ogai"
        }
    }
}

struct TVPanel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 22)
                    .fill(TVTheme.panel)
                    .shadow(color: TVTheme.ink.opacity(0.18), radius: 0, x: 3, y: 4)
            }
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(TVTheme.ink, lineWidth: 2))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = TVTheme.lime
    var textColor: Color = TVTheme.ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TVTheme.displayFont(17, relativeTo: .headline))
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 16)
            .foregroundStyle(textColor)
            .background {
                RoundedRectangle(cornerRadius: 17)
                    .fill(color)
                    .shadow(color: TVTheme.ink.opacity(0.25), radius: 0, x: 2, y: 4)
            }
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(TVTheme.ink, lineWidth: 2))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct PopBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var start = Date()

    private let bubbles: [(x: Double, diameter: Double, phase: Double, duration: Double, opacity: Double)] = [
        (0.94, 220, 0.61, 85, 0.7), (0.03, 160, 0.30, 105, 0.6),
        (0.65, 92, 0.03, 95, 0.6), (0.34, 64, 0.86, 115, 0.6)
    ]

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || scenePhase != .active)) { context in
                let elapsed = reduceMotion ? 0 : max(0, context.date.timeIntervalSince(start))
                ZStack {
                    TVTheme.background
                    ForEach(bubbles.indices, id: \.self) { index in
                        let bubble = bubbles[index]
                        let phase = (elapsed / bubble.duration + bubble.phase).truncatingRemainder(dividingBy: 1)
                        Circle().fill(TVTheme.panel.opacity(bubble.opacity))
                            .frame(width: bubble.diameter, height: bubble.diameter)
                            .position(x: geometry.size.width * bubble.x + sin(elapsed / 6 + Double(index)) * 14,
                                      y: (1 - phase) * (geometry.size.height + 2 * bubble.diameter) - bubble.diameter)
                    }
                }.frame(width: geometry.size.width, height: geometry.size.height).clipped()
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct CardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.83 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
