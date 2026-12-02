import SwiftUI
import TelopperCore

enum TVTheme {
    static let background = Color(red: 0.045, green: 0.06, blue: 0.09)
    static let panel = Color(red: 0.085, green: 0.105, blue: 0.145)
    static let lime = Color(red: 0.83, green: 0.98, blue: 0.30)
    static let cyan = Color(red: 0.38, green: 0.87, blue: 0.98)
    static let secondary = Color(red: 0.67, green: 0.72, blue: 0.79)

    static func font(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("NotoSansJP-Regular", size: size, relativeTo: style)
    }

    static func number(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Inter-Regular", size: size, relativeTo: style).monospacedDigit()
    }

    static func accent(for style: ProgramStyle) -> Color {
        style == .variety ? lime : cyan
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let value = max(0, Int(seconds))
        return String(format: "%02d:%02d", value / 60, value % 60)
    }
}

struct TVPanel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.08)))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = TVTheme.lime

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TVTheme.font(17, relativeTo: .headline).weight(.bold))
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 16)
            .foregroundStyle(TVTheme.background)
            .background(color, in: RoundedRectangle(cornerRadius: 17))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
