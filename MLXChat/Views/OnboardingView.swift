import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: ModelStore

    private var picks: [LocalModel] {
        let ids = ["smol-135", "qwen-05", "llama32-1", "gemma2-2"]
        return ids.compactMap { id in store.models.first { $0.id == id } }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack {
                    LinearGradient(colors: [Theme.accent, Color(hex: 0xd98a2e)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .foregroundColor(Theme.onAccent)
                }
                .frame(width: 64, height: 64)
                .cornerRadius(18)
                .padding(.top, 48)
                .padding(.bottom, 18)

                Text("Welcome to MLX Chat")
                    .font(.system(size: 19, weight: .bold))
                    .padding(.bottom, 8)

                Text("Chat runs entirely on this Mac using Apple's MLX framework — no internet needed once a model is installed, and nothing you type ever leaves your device. Download a small model below to get started.")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)
                    .padding(.bottom, 30)

                steps.padding(.bottom, 34)

                Text("RECOMMENDED FOR A FIRST DOWNLOAD")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.6)
                    .foregroundColor(Theme.textTertiary)
                    .frame(maxWidth: 620, alignment: .leading)
                    .padding(.bottom, 12)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    ForEach(picks) { model in
                        OnboardingCard(model: model)
                    }
                }
                .frame(maxWidth: 620)

                HStack(spacing: 6) {
                    Image(systemName: "chevron.right").font(.system(size: 10))
                    Text("More models are available anytime in the sidebar under \u{201C}Available Models\u{201D}")
                }
                .font(.system(size: 11.5))
                .foregroundColor(Theme.textTertiary)
                .padding(.top, 18)
                .padding(.bottom, 32)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var steps: some View {
        HStack(spacing: 0) {
            stepView(num: 1, label: "Choose a model", done: true)
            connector
            stepView(num: 2, label: "Download it", done: false)
            connector
            stepView(num: 3, label: "Start chatting", done: false)
        }
    }

    private func stepView(num: Int, label: String, done: Bool) -> some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(done ? Theme.accentDim2 : Theme.bgElevated)
                    .overlay(Circle().stroke(done ? Theme.accent : Theme.borderStrong, lineWidth: 1))
                Text("\(num)").font(Theme.mono(10.5)).foregroundColor(done ? Theme.accentStrong : Theme.textTertiary)
            }
            .frame(width: 20, height: 20)
            Text(label).font(.system(size: 11.5)).foregroundColor(done ? Theme.textSecondary : Theme.textTertiary)
        }
    }

    private var connector: some View {
        Rectangle().fill(Theme.borderStrong).frame(width: 34, height: 1).padding(.horizontal, 10)
    }
}

struct OnboardingCard: View {
    @EnvironmentObject var store: ModelStore
    let model: LocalModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(model.isRecommended ? Theme.accentDim2 : Theme.bgElevatedHover)
                    .frame(width: 32, height: 32)
                    .overlay(Text(model.initials).font(Theme.mono(12, weight: .bold)).foregroundColor(model.isRecommended ? Theme.accentStrong : Theme.textSecondary))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(model.name).font(.system(size: 13, weight: .bold))
                        if model.isRecommended {
                            Text("RECOMMENDED")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(Theme.accentStrong)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(Theme.accentDim2)
                                .cornerRadius(4)
                        }
                    }
                    Text("\(model.params) · \(model.quant) · \(model.sizeLabel)")
                        .font(Theme.mono(10.5)).foregroundColor(Theme.textTertiary)
                }
            }

            Text(model.desc)
                .font(.system(size: 11.5))
                .foregroundColor(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            control
        }
        .padding(14)
        .background(
            model.isRecommended
                ? LinearGradient(colors: [Theme.accentDim, Theme.bgElevated], startPoint: .top, endPoint: .bottom)
                : LinearGradient(colors: [Theme.bgElevated], startPoint: .top, endPoint: .bottom)
        )
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(model.isRecommended ? Theme.accentDim2 : Theme.border, lineWidth: 1))
        .cornerRadius(11)
    }

    @ViewBuilder
    private var control: some View {
        if model.isDownloading {
            VStack(spacing: 4) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.bgElevatedHover)
                        Capsule().fill(Theme.accent).frame(width: geo.size.width * model.progress / 100)
                    }
                }
                .frame(height: 5)
                Text("\(Int(model.progress))%").font(Theme.mono(10.5)).foregroundColor(Theme.textTertiary)
            }
        } else {
            Button {
                store.requestDownload(model.id)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.down").font(.system(size: 10, weight: .bold))
                    Text("Download").font(.system(size: 12, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(model.isRecommended ? Theme.accent : Theme.bgElevatedHover)
                .foregroundColor(model.isRecommended ? Theme.onAccent : Theme.textPrimary)
                .cornerRadius(7)
            }
            .buttonStyle(.plain)
        }
    }
}
