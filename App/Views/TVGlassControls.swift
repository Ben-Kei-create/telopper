import SwiftUI
import UIKit

extension View {
    func tvGlass<S: InsettableShape>(in shape: S, interactive: Bool = false) -> some View {
        modifier(TVGlassSurface(shape: shape, interactive: interactive))
    }

    func tvGlassInput() -> some View {
        padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 48)
            .tvGlass(in: RoundedRectangle(cornerRadius: 16))
    }

    func tvToast(_ toast: Binding<TVToast?>) -> some View {
        modifier(TVToastPresenter(toast: toast))
    }
}

private struct TVGlassSurface<S: InsettableShape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let shape: S
    let interactive: Bool

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(TVTheme.panel, in: shape)
                .overlay { shape.strokeBorder(TVTheme.ink.opacity(0.3)).allowsHitTesting(false) }
        } else if #available(iOS 26.0, *) {
            content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            content
                .background(.regularMaterial, in: shape)
                .overlay { shape.strokeBorder(TVTheme.ink.opacity(0.18)).allowsHitTesting(false) }
        }
    }
}

struct TVGlassBadge: View {
    let title: String
    var symbol: String? = nil
    var accent: Color = TVTheme.pink

    var body: some View {
        HStack(spacing: 6) {
            if let symbol {
                Image(systemName: symbol).font(.caption2).accessibilityHidden(true)
            }
            Text(title).fixedSize(horizontal: false, vertical: true)
        }
        .font(TVTheme.font(11, relativeTo: .caption).weight(.bold))
        .foregroundStyle(accent)
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .tvGlass(in: Capsule())
    }
}

struct TVCheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .opacity(configuration.isOn ? 1 : 0)
                    .frame(width: 24, height: 24)
                    .background(configuration.isOn ? TVTheme.ink : .clear, in: RoundedRectangle(cornerRadius: 7))
                    .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(TVTheme.ink.opacity(0.65)) }
                    .tvGlass(in: RoundedRectangle(cornerRadius: 7), interactive: true)
                    .accessibilityHidden(true)
                configuration.label
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.switch)
        }
    }
}

struct TVSearchField: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(TVTheme.secondary)
                .accessibilityHidden(true)
            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(TVTheme.secondary))
                .font(TVTheme.font(14))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(TVTheme.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("検索をクリア")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, text.isEmpty ? 14 : 4)
        .frame(minHeight: 52)
        .tvGlass(in: Capsule())
    }
}

struct TVGlassSelect<Value: Hashable, Options: View>: View {
    let title: String
    let value: String
    @Binding var selection: Value
    @ViewBuilder var options: Options

    var body: some View {
        Menu {
            Picker(title, selection: $selection) { options }
                .pickerStyle(.inline)
        } label: {
            HStack(spacing: 10) {
                Text(title)
                Spacer(minLength: 0)
                Text(value).foregroundStyle(TVTheme.secondary)
                    .multilineTextAlignment(.trailing)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.bold))
                    .accessibilityHidden(true)
            }
            .font(TVTheme.font(13).weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .tvGlass(in: RoundedRectangle(cornerRadius: 15), interactive: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

struct TVToast: Identifiable {
    let id = UUID()
    let message: String
}

private struct TVToastPresenter: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Binding var toast: TVToast?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let toast {
                    Label(toast.message, systemImage: "checkmark.circle.fill")
                        .font(TVTheme.font(14, relativeTo: .subheadline).weight(.bold))
                        .foregroundStyle(TVTheme.ink)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .tvGlass(in: Capsule())
                        .padding(.horizontal, 24)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: toast?.id)
            .task(id: toast?.id) {
                guard let current = toast else { return }
                if voiceOver { UIAccessibility.post(notification: .announcement, argument: current.message) }
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled, toast?.id == current.id else { return }
                toast = nil
            }
    }
}
