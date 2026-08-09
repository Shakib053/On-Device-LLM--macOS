import SwiftUI

struct SettingsDrawerView: View {
    @EnvironmentObject var store: ModelStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("GENERATION SETTINGS")
                .font(.system(size: 12, weight: .bold))
                .tracking(0.5)
                .foregroundColor(Theme.textTertiary)

            settingSlider(title: "Temperature", value: $store.temperature, range: 0...1.5, format: "%.2f")
            settingSlider(title: "Top P", value: $store.topP, range: 0...1, format: "%.2f")
            settingSlider(title: "Context Length", value: $store.contextLength, range: 512...8192, format: "%.0f")

            VStack(alignment: .leading, spacing: 6) {
                Text("System Prompt").font(.system(size: 12)).foregroundColor(Theme.textSecondary)
                TextEditor(text: $store.systemPrompt)
                    .font(.system(size: 12))
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .background(Theme.bgElevated)
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.border, lineWidth: 1))
                    .cornerRadius(7)
                    .frame(height: 64)
            }

            Spacer()
        }
        .padding(16)
        .frame(width: 250)
        .background(Theme.bgSidebar)
        .overlay(Rectangle().frame(width: 1).foregroundColor(Theme.border), alignment: .leading)
    }

    private func settingSlider(title: String, value: Binding<Double>, range: ClosedRange<Double>, format: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 12)).foregroundColor(Theme.textSecondary)
                Spacer()
                Text(String(format: format, value.wrappedValue))
                    .font(Theme.mono(12, weight: .semibold))
                    .foregroundColor(Theme.textPrimary)
            }
            Slider(value: value, in: range)
                .tint(Theme.accent)
        }
    }
}
