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
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                TVTheme.background
                Circle().fill(TVTheme.panel.opacity(0.7))
                    .frame(width: 220, height: 220)
                    .position(x: geometry.size.width * 0.94, y: geometry.size.height * 0.32)
                Circle().fill(TVTheme.panel.opacity(0.6))
                    .frame(width: 160, height: 160)
                    .position(x: 12, y: geometry.size.height * 0.76)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
