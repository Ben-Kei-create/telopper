import SwiftUI
import TelopperCore

struct ConversationSummaryCard: View {
    let session: RecordingSession

    var body: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 14) {
                Label("会話のかたち", systemImage: "sparkles")
                    .font(TVTheme.font(14).weight(.bold))
                if let summary = ConversationSummary.make(for: session) {
                    ConversationRadar(summary: summary)
                    Text("たとえるなら")
                        .font(TVTheme.font(12).weight(.bold))
                        .foregroundStyle(TVTheme.secondary)
                    Text(summary.title)
                        .font(TVTheme.displayFont(25, relativeTo: .title2))
                        .foregroundStyle(TVTheme.pink)
                        .fixedSize(horizontal: false, vertical: true)
                    let examples = summary.words.prefix(6).map { "「\($0)」" }.joined(separator: "・")
                    Text(summary.words.count > 6 ? "\(examples) ほか" : examples)
                        .font(TVTheme.font(13))
                    Text("会話に出た登録語のうち、それぞれの特徴を持つ語の割合です。")
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.secondary)
                } else {
                    Text("特徴のある登録語が2種類以上出ると、会話のかたちが表示されます。")
                        .font(TVTheme.font(13))
                        .foregroundStyle(TVTheme.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct ConversationRadar: View {
    let summary: ConversationSummary
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let axes = ConversationAxis.allCases

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { geometry in
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                let radius = max(0, min(center.x - 50, center.y - 25))
                ZStack {
                    ForEach(1...4, id: \.self) { ring in
                        polygon(center: center, radius: radius) { _ in Double(ring) / 4 }
                            .stroke(TVTheme.ink.opacity(0.16), lineWidth: 1)
                    }
                    Path { path in
                        for index in axes.indices {
                            path.move(to: center)
                            path.addLine(to: point(index, center: center, radius: radius))
                        }
                    }
                    .stroke(TVTheme.ink.opacity(0.12), lineWidth: 1)
                    let outline = polygon(center: center, radius: radius) { summary.fraction(for: $0) }
                    outline.fill(TVTheme.pink.opacity(0.24))
                    outline.stroke(TVTheme.pink, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                    ForEach(Array(axes.enumerated()), id: \.element) { index, axis in
                        let fraction = summary.fraction(for: axis)
                        if fraction > 0 {
                            Circle()
                                .fill(TVTheme.pink)
                                .frame(width: 6, height: 6)
                                .position(point(index, center: center, radius: radius * CGFloat(fraction)))
                        }
                        if !dynamicTypeSize.isAccessibilitySize {
                            Text(axis.title)
                                .font(TVTheme.font(11, relativeTo: .caption).weight(.bold))
                                .fixedSize()
                                .position(point(index, center: center, radius: radius + 16))
                        }
                    }
                }
            }
            .frame(height: 252)
            .frame(maxWidth: 320)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("会話のレーダーチャート")
            .accessibilityValue(axes.map { axis in
                "\(axis.title) \(percent(for: axis))"
            }.joined(separator: "、"))
            .accessibilityHidden(dynamicTypeSize.isAccessibilitySize)

            if dynamicTypeSize.isAccessibilitySize {
                ForEach(axes) { axis in
                    Text("\(axis.title) \(percent(for: axis))")
                        .font(TVTheme.font(13))
                }
            }
        }
    }

    private func percent(for axis: ConversationAxis) -> String {
        summary.fraction(for: axis).formatted(.percent.precision(.fractionLength(0)))
    }

    private func polygon(center: CGPoint, radius: CGFloat,
                         fraction: (ConversationAxis) -> Double) -> Path {
        Path { path in
            for (index, axis) in axes.enumerated() {
                let vertex = point(index, center: center, radius: radius * CGFloat(fraction(axis)))
                if index == 0 { path.move(to: vertex) }
                else { path.addLine(to: vertex) }
            }
            path.closeSubpath()
        }
    }

    private func point(_ index: Int, center: CGPoint, radius: CGFloat) -> CGPoint {
        let angle = Double(index) * .pi / 4 - .pi / 2
        return CGPoint(x: center.x + radius * CGFloat(cos(angle)),
                       y: center.y + radius * CGFloat(sin(angle)))
    }
}
