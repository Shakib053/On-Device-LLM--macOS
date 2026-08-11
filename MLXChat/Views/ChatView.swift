import SwiftUI

struct ChatView: View {
    @EnvironmentObject var store: ModelStore
    @State private var inputText: String = ""

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(Theme.border)

            if !store.hasAnyDownloaded {
                OnboardingView()
            } else if store.activeChatSession == nil {
                emptyStateNoChat
            } else {
                messagesList
                Divider().overlay(Theme.border)
                composer
            }
        }
        .background(Theme.bgPanel)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            if !store.hasAnyDownloaded {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Welcome to MLX Chat").font(.system(size: 13.5, weight: .bold))
                    Text("no model installed yet").font(Theme.mono(11)).foregroundColor(Theme.textTertiary)
                }
                Spacer()
            } else if let m = store.activeModel {
                VStack(alignment: .leading, spacing: 1) {
                    Text(m.name).font(.system(size: 13.5, weight: .bold))
                    Text("\(m.params) · \(m.quant) · \(m.sizeLabel)").font(Theme.mono(11)).foregroundColor(Theme.textTertiary)
                }
                Spacer()
                pulseMeter
                statChip
                Button { store.showSettings.toggle() } label: {
                    Image(systemName: "gearshape")
                        .foregroundColor(Theme.textSecondary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .help("Generation settings")
            } else {
                Text("No model selected").font(.system(size: 13.5, weight: .bold)).foregroundColor(Theme.textTertiary)
                Spacer()
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 52)
    }

    private var pulseMeter: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(0..<store.pulseLevels.count, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.accent)
                    .frame(width: 3, height: store.pulseLevels[i])
                    .opacity(store.isGenerating ? 0.85 : 0.35)
            }
        }
        .frame(height: 16)
        .animation(.easeInOut(duration: 0.12), value: store.pulseLevels)
    }

    private var statChip: some View {
        Text("\(store.tokensPerSecond) tok/s")
            .font(Theme.mono(11))
            .foregroundColor(Theme.textSecondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Theme.bgElevated)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.border, lineWidth: 1))
            .cornerRadius(6)
    }

    // MARK: Messages

    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if let session = store.activeChatSession, !session.messages.isEmpty {
                    LazyVStack(spacing: 8) {
                        ForEach(session.messages) { msg in
                            MessageBubble(message: msg, modelInitials: store.activeModel?.initials ?? "AI")
                                .id(msg.id)
                        }
                    }
                    .padding(.vertical, 22)
                    .onChange(of: session.messages.last?.text) {
                        if let last = session.messages.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                    .onAppear {
                        if let last = session.messages.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                } else {
                    sayHelloState
                }
            }
        }
    }

    private var sayHelloState: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Theme.bgElevated).frame(width: 56, height: 56)
                Image(systemName: "bubble.left.and.bubble.right").foregroundColor(Theme.textTertiary)
            }
            Text("Say hello to \(store.activeModel?.name ?? "your model")")
                .font(.system(size: 15)).foregroundColor(Theme.textSecondary)
            Text("Runs fully on-device — nothing leaves this Mac. Try asking it something below.")
                .font(.system(size: 12.5)).foregroundColor(Theme.textTertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }

    private var emptyStateNoChat: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Theme.bgElevated).frame(width: 56, height: 56)
                Image(systemName: "bubble.left").foregroundColor(Theme.textTertiary)
            }
            Text("No chat selected").font(.system(size: 15)).foregroundColor(Theme.textSecondary)
            Text("Select a chat from the sidebar or tap \u{201C}New Chat\u{201D} to start one.")
                .font(.system(size: 12.5)).foregroundColor(Theme.textTertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Composer

    private var composer: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Message the model…", text: $inputText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...5)
                    .font(.system(size: 13.5))
                    .onSubmit { send() }

                Button(action: store.isGenerating ? store.stopGeneration : send) {
                    Image(systemName: store.isGenerating ? "stop.fill" : "paperplane.fill")
                        .font(.system(size: 12))
                        .foregroundColor(
                            store.isGenerating ? Color.white
                                : (canSend ? Theme.onAccent : Theme.textTertiary)
                        )
                        .frame(width: 30, height: 30)
                        .background(
                            store.isGenerating ? Theme.danger
                                : (canSend ? Theme.accent : Theme.bgElevated)
                        )
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .disabled(!canSend && !store.isGenerating)
                .help(store.isGenerating ? "Stop generating" : "Send")
            }
            .padding(8)
            .background(Theme.bgElevated)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.borderStrong, lineWidth: 1))
            .cornerRadius(12)

            Text("Enter to send · running fully on-device via MLX")
                .font(Theme.mono(10.5))
                .foregroundColor(Theme.textTertiary)
                .padding(.leading, 4)
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 16)
    }

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !store.isGenerating
    }

    private func send() {
        guard canSend else { return }
        let text = inputText
        inputText = ""
        store.send(text)
    }
}

// MARK: - Message bubble

struct MessageBubble: View {
    let message: ChatMessage
    let modelInitials: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if message.role == .user { Spacer(minLength: 60) }

            if message.role == .assistant {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Theme.accentDim2)
                    .frame(width: 26, height: 26)
                    .overlay(Text(modelInitials).font(Theme.mono(11, weight: .bold)).foregroundColor(Theme.accentStrong))
            }

            HStack(spacing: 0) {
                Text(message.text)
                if message.isStreaming {
                    Rectangle().fill(Theme.accent).frame(width: 6, height: 13).opacity(0.9)
                }
            }
            .font(.system(size: 13.5))
            .foregroundColor(message.role == .user ? Color(hex: 0xffe6c2) : Theme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(message.role == .user ? Theme.userBubble : Theme.bgElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(message.role == .user ? Color(hex: 0xffb454, opacity: 0.22) : Theme.border, lineWidth: 1)
            )
            .cornerRadius(14)

            if message.role == .assistant { Spacer(minLength: 60) }
        }
        .padding(.horizontal, 24)
    }
}
