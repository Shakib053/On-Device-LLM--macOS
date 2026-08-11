import SwiftUI

struct ChatListView: View {
    @EnvironmentObject var store: ModelStore
    @State private var searchText = ""

    private var filteredSessions: [ChatSession] {
        if searchText.isEmpty { return store.chatSessions }
        return store.chatSessions.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            searchField
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 8)

            newChatButton
                .padding(.horizontal, 12)
                .padding(.bottom, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    if filteredSessions.isEmpty {
                        emptyState
                    } else {
                        ForEach(filteredSessions) { session in
                            ChatRow(session: session, isActive: session.id == store.activeChatSessionId)
                                .onTapGesture { store.selectChat(session.id) }
                        }
                    }
                }
                .padding(.bottom, 12)
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12))
                .foregroundColor(Theme.textTertiary)
            TextField("Search chats", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(Theme.bgElevated)
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.border, lineWidth: 1))
        .cornerRadius(7)
    }

    // MARK: - New Chat Button

    private var newChatButton: some View {
        Button {
            store.createNewChat()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .semibold))
                Text("New Chat")
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundColor(Theme.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(Theme.bgElevated)
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.borderStrong, lineWidth: 1))
            .cornerRadius(7)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 6) {
            Text("No chats yet.")
                .font(.system(size: 13))
                .foregroundColor(Theme.textSecondary)
            Text("Tap \u{201C}New Chat\u{201D} above to start one.")
                .font(.system(size: 12))
                .foregroundColor(Theme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}

// MARK: - Chat Row

struct ChatRow: View {
    let session: ChatSession
    let isActive: Bool
    @EnvironmentObject var store: ModelStore
    @State private var hovering = false

    private var modelName: String {
        store.models.first(where: { $0.id == session.modelId })?.name ?? "Unknown"
    }

    private var relativeTime: String {
        session.createdAt.formatted(.relative(presentation: .named))
    }

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 7)
                .fill(isActive ? Theme.accentDim2 : Theme.bgElevated)
                .frame(width: 30, height: 30)
                .overlay(
                    Image(systemName: "bubble.left")
                        .font(.system(size: 12))
                        .foregroundColor(isActive ? Theme.accentStrong : Theme.textSecondary)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(session.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(isActive ? Theme.accentStrong : Theme.textPrimary)
                    .lineLimit(1)
                Text("\(modelName) · \(relativeTime)")
                    .font(Theme.mono(11))
                    .foregroundColor(Theme.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if hovering {
                Button {
                    store.deleteChat(session.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textTertiary)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help("Delete chat")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isActive ? Theme.accentDim : (hovering ? Theme.bgElevated : Color.clear))
        .cornerRadius(7)
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }
}
