import SwiftUI

/// Layout-only test banner. No ad SDK, tracking, network request, or clickable ad.
struct TestAdBar: View {
    var body: some View {
        HStack(spacing: 10) {
            Text("AD")
                .font(.system(size: 10, weight: .bold))
                .padding(.horizontal, 5).padding(.vertical, 3)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(TVTheme.secondary.opacity(0.5)))
            Text("テスト広告")
                .font(TVTheme.font(12).weight(.bold))
            Spacer(minLength: 0)
            Text("サンプル")
                .font(TVTheme.font(10, relativeTo: .caption))
        }
        .foregroundStyle(TVTheme.secondary)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(TVTheme.panel)
        .overlay(alignment: .top) { Rectangle().fill(TVTheme.ink.opacity(0.12)).frame(height: 1) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("テスト広告、配置確認用のサンプル")
    }
}

extension View {
    func testAdBar() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { TestAdBar() }
    }
}
