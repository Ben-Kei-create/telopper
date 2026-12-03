import SwiftUI

/// A short, silent burst drawn with the app's own colors. Never blocks touches.
struct CelebrationBurst: View {
    @State private var progress = 0.0
    private let colors = [TVTheme.pink, TVTheme.lime, TVTheme.ink]

    var body: some View {
        GeometryReader { geometry in
            ForEach(0..<24, id: \.self) { index in
                let angle = Double(index) * .pi * 2 / 24
                let distance = Double(65 + index % 5 * 20)
                RoundedRectangle(cornerRadius: 2)
                    .fill(colors[index % colors.count])
                    .frame(width: index.isMultiple(of: 2) ? 7 : 10, height: 5)
                    .rotationEffect(.degrees(progress * Double(index.isMultiple(of: 2) ? 260 : -220)))
                    .position(x: geometry.size.width / 2 + cos(angle) * distance * progress,
                              y: 55 + sin(angle) * distance * progress + 65 * progress * progress)
                    .opacity(progress < 0.7 ? 1 : max(0, (1 - progress) / 0.3))
            }
        }
        .frame(height: 230)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeOut(duration: 1.1)) { progress = 1 }
        }
    }
}
