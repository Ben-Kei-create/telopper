import SwiftUI
import TelopperCore

struct ConversationSummaryCard: View {
    let session: RecordingSession
    var revealStage: Int = 4

    var body: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 14) {
                Label("会話のかたち", systemImage: "sparkles")
                    .font(TVTheme.font(14).weight(.bold))
                if let summary = ConversationSummary.make(for: session) {
                    ConversationProfileChart(summary: summary)
                    if revealStage >= 2 {
                        Text("\(summary.title)みたいな会話")
                            .id(RecordingResultSection.title)
                            .font(TVTheme.displayFont(25, relativeTo: .title2))
                            .foregroundStyle(TVTheme.pink)
                            .fixedSize(horizontal: false, vertical: true)
                        let examples = summary.words.prefix(6).map { "「\($0)」" }.joined(separator: "・")
                        Text(summary.words.count > 6 ? "\(examples) ほか" : examples)
                            .font(TVTheme.font(13))
                    }
                } else if let scene = session.conversationScene {
                    Text("\(scene)みたいな会話")
                        .font(TVTheme.displayFont(25, relativeTo: .title2))
                        .foregroundStyle(TVTheme.pink)
                } else {
                    Text("登録語が2種類必要です")
                        .font(TVTheme.font(13))
                        .foregroundStyle(TVTheme.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct ConversationProfileChart: View {
    let summary: ConversationSummary
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private struct Axis: Identifiable {
        let title: String
        let fraction: Double
        var value: String { fraction.formatted(.percent.precision(.fractionLength(0))) }
        var id: String { title }
    }

    private var axes: [Axis] {
        ConversationAxis.allCases.map { axis in
            Axis(title: axis.title, fraction: summary.fraction(for: axis))
        } + [Axis(title: "時代", fraction: summary.periodClueFraction)]
    }

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(axes) { axis in
                    Text("\(axis.title) \(axis.value)")
                        .font(TVTheme.font(13))
                }
            }
        } else {
            let axes = self.axes
            GeometryReader { geometry in
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                let innerRadius: CGFloat = 18
                let radius = max(innerRadius, min(center.x - 50, center.y - 29))
                let length = radius - innerRadius
                ZStack {
                    ForEach(Array(axes.enumerated()), id: \.element.id) { index, axis in
                        let angle = Angle.degrees(Double(index) * 360 / Double(axes.count))
                        ZStack(alignment: .bottom) {
                            Capsule().fill(TVTheme.ink.opacity(0.10))
                            Capsule().fill(TVTheme.pink)
                                .frame(height: length * CGFloat(axis.fraction))
                        }
                        .frame(width: 12, height: length)
                        .rotationEffect(angle)
                        .position(point(center: center, radius: innerRadius + length / 2, angle: angle))

                        Text(axis.title)
                            .font(TVTheme.font(11, relativeTo: .caption).weight(.bold))
                            .fixedSize()
                            .position(point(center: center, radius: radius + 16, angle: angle))
                    }
                }
            }
            .frame(height: 216)
            .frame(maxWidth: 320)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("会話の特徴")
            .accessibilityValue(axes.map { axis in
                "\(axis.title) \(axis.value)"
            }.joined(separator: "、"))
        }
    }

    private func point(center: CGPoint, radius: CGFloat, angle: Angle) -> CGPoint {
        CGPoint(x: center.x + radius * CGFloat(sin(angle.radians)),
                y: center.y - radius * CGFloat(cos(angle.radians)))
    }
}
