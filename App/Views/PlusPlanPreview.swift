#if DEBUG
import SwiftUI

struct PlusPlanPreview: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingBenefits = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                TVGlassBadge(title: "プラン案", symbol: "sparkle")
                Text("テロッパー PLUS")
                    .font(TVTheme.displayFont(30, relativeTo: .largeTitle))
                    .accessibilityAddTraits(.isHeader)
                TVPanel {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 24) { durations }
                        VStack(alignment: .leading, spacing: 16) { durations }
                    }
                }
                if showingBenefits {
                    VStack(alignment: .leading, spacing: 18) {
                        Label("1回の収録を最大30分に", systemImage: "timer")
                        Label("お気に入りのことばをまとめる", systemImage: "bookmark")
                        Label("履歴の字幕をテキストに書き出す", systemImage: "square.and.arrow.up")
                    }
                    .font(TVTheme.font(16).weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .tvGlass(in: RoundedRectangle(cornerRadius: 22))
                } else {
                    Button("特典案を見る") {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { showingBenefits = true }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            }
            .padding(24)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(PopBackdrop())
        .foregroundStyle(TVTheme.ink)
        .navigationTitle("PLUS プレビュー")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if !reduceMotion { sweep }
        }
    }

    @ViewBuilder private var durations: some View {
        duration("通常", minutes: 10, accent: TVTheme.ink)
        duration("PLUS案", minutes: 30, accent: TVTheme.pink)
    }

    private func duration(_ title: String, minutes: Int, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(TVTheme.font(13, relativeTo: .caption))
            Text("\(minutes)分")
                .font(TVTheme.displayFont(36, relativeTo: .largeTitle))
                .foregroundStyle(accent)
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }

    private var sweep: some View {
        GeometryReader { geometry in
            let diameter = 2 * max(geometry.size.width, geometry.size.height)
            KeyframeAnimator(initialValue: SweepFrame(), trigger: showingBenefits) { frame in
                Circle()
                    .strokeBorder(
                        AngularGradient(colors: [TVTheme.lime, TVTheme.pink, TVTheme.background, TVTheme.lime], center: .center),
                        lineWidth: 34
                    )
                    .frame(width: diameter, height: diameter)
                    .scaleEffect(frame.scale)
                    .opacity(frame.opacity)
                    .position(x: geometry.size.width / 2, y: geometry.size.height * 0.62)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    LinearKeyframe(1, duration: 0.65)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(0.55, duration: 0.1)
                    CubicKeyframe(0, duration: 0.55)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct SweepFrame {
    var scale: CGFloat = 0.03
    var opacity: Double = 0
}
#endif
