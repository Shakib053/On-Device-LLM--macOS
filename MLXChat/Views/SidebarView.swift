import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var store: ModelStore

    var body: some View {
        VStack(spacing: 0) {
            tabBar
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 10)

            if store.sidebarTab == .models {
                modelsContent
            } else {
                ChatListView()
            }

            capacityRow
                .padding(.horizontal, 16)
                .padding(.top, 9)
                .padding(.bottom, 3)

            storageFooter
        }
        .background(Theme.bgSidebar)
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(SidebarTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        store.sidebarTab = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.system(size: 13, weight: store.sidebarTab == tab ? .semibold : .regular))
                        .foregroundColor(store.sidebarTab == tab ? Theme.textPrimary : Theme.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            store.sidebarTab == tab
                                ? Theme.bgElevated
                                : Color.clear
                        )
                        .cornerRadius(7)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.bgElevated.opacity(0.5))
        .cornerRadius(10)
    }

    // MARK: - Models Tab Content

    private var modelsContent: some View {
        VStack(spacing: 0) {
            searchField
                .padding(.horizontal, 12)
                .padding(.bottom, 8)

            if store.pendingNewChat {
                newChatPrompt
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    if !store.filteredDownloaded.isEmpty {
                        sectionLabel("On This Mac")
                        ForEach(store.filteredDownloaded) { model in
                            DownloadedModelRow(model: model)
                        }
                    }
                    if !store.filteredAvailable.isEmpty {
                        sectionLabel("Available Models")
                        ForEach(store.filteredAvailable) { model in
                            AvailableModelRow(model: model)
                        }
                    }
                    if store.filteredDownloaded.isEmpty && store.filteredAvailable.isEmpty {
                        Text("No models match \u{201C}\(store.searchText)\u{201D}")
                            .font(.system(size: 12.5))
                            .foregroundColor(Theme.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 20)
                    }
                }
                .padding(.bottom, 12)
            }
        }
    }

    // MARK: - New Chat Prompt

    private var newChatPrompt: some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.left")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.accent)
            Text("Pick a model to start chatting")
                .font(.system(size: 12))
                .foregroundColor(Theme.textSecondary)
            Spacer()
            Button {
                store.pendingNewChat = false
            } label: {
                Text("Cancel")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 10)
        .background(Theme.accentDim)
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.accent, opacity: 0.2, lineWidth: 1))
        .cornerRadius(7)
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12))
                .foregroundColor(Theme.textTertiary)
            TextField("Search models", text: $store.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(Theme.bgElevated)
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.border, lineWidth: 1))
        .cornerRadius(7)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(Theme.textTertiary)
            .tracking(0.6)
            .padding(.top, 14)
            .padding(.bottom, 6)
            .padding(.horizontal, 16)
    }

    private var capacityRow: some View {
        let used = store.occupyingModels.count
        let full = used >= ModelStore.maxModels
        return HStack(spacing: 7) {
            HStack(spacing: 4) {
                ForEach(0..<ModelStore.maxModels, id: \.self) { i in
                    Circle()
                        .fill(i < used ? Theme.accent : Theme.bgElevatedHover)
                        .frame(width: 6, height: 6)
                }
            }
            Text("\(used)/\(ModelStore.maxModels) model slots used" + (full ? " — swap to add another" : ""))
                .font(Theme.mono(10.5))
            Spacer()
        }
        .foregroundColor(full ? Theme.accentStrong : Theme.textTertiary)
    }

    private var storageFooter: some View {
        HStack {
            Text("On-device storage")
            Spacer()
            (Text(formattedSize(store.totalStorageGB)).bold().foregroundColor(Theme.textSecondary)
                + Text(" used"))
        }
        .font(Theme.mono(11))
        .foregroundColor(Theme.textTertiary)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .overlay(Rectangle().frame(height: 1).foregroundColor(Theme.border), alignment: .top)
    }

    private func formattedSize(_ gb: Double) -> String {
        gb < 1 ? "\(Int((gb * 1000).rounded())) MB" : String(format: "%.1f GB", gb)
    }
}

// MARK: - Rows

struct DownloadedModelRow: View {
    @EnvironmentObject var store: ModelStore
    let model: LocalModel
    @State private var hovering = false

    private var isActive: Bool { store.activeModelId == model.id }

    var body: some View {
        HStack(spacing: 10) {
            avatar
            VStack(alignment: .leading, spacing: 1) {
                Text(model.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(isActive ? Theme.accentStrong : Theme.textPrimary)
                    .lineLimit(1)
                Text("\(model.params) · \(model.quant) · \(model.sizeLabel)")
                    .font(Theme.mono(11))
                    .foregroundColor(Theme.textTertiary)
            }
            Spacer(minLength: 4)
            if hovering {
                Button {
                    store.removeModel(model.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textTertiary)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help("Remove from this Mac")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isActive ? Theme.accentDim : (hovering ? Theme.bgElevated : Color.clear))
        .cornerRadius(7)
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            if store.pendingNewChat {
                store.startChatWithModel(model.id)
            } else {
                store.setActive(model.id)
            }
        }
        .onHover { hovering = $0 }
    }

    private var avatar: some View {
        RoundedRectangle(cornerRadius: 7)
            .fill(isActive ? Theme.accentDim2 : Theme.bgElevated)
            .frame(width: 30, height: 30)
            .overlay(
                Text(model.initials)
                    .font(Theme.mono(11, weight: .bold))
                    .foregroundColor(isActive ? Theme.accentStrong : Theme.textSecondary)
            )
    }
}

struct AvailableModelRow: View {
    @EnvironmentObject var store: ModelStore
    let model: LocalModel

    private var atCapacity: Bool { store.occupyingModels.count >= ModelStore.maxModels }

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Theme.bgElevatedHover)
                .frame(width: 32, height: 32)
                .overlay(Text(model.initials).font(Theme.mono(12, weight: .bold)).foregroundColor(Theme.textSecondary))

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(model.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    Text(model.quant)
                        .font(Theme.mono(9.5, weight: .bold))
                        .foregroundColor(Theme.textTertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Theme.bgElevated)
                        .cornerRadius(4)
                }
                Text("\(model.params) · \(model.sizeLabel) · \(model.desc)")
                    .font(Theme.mono(11))
                    .foregroundColor(Theme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            control
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private var control: some View {
        if model.isDownloading {
            ZStack {
                Circle().stroke(Theme.borderStrong, lineWidth: 2)
                Circle()
                    .trim(from: 0, to: model.progress / 100)
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(model.progress))")
                    .font(Theme.mono(7.5))
                    .foregroundColor(Theme.textSecondary)
            }
            .frame(width: 26, height: 26)
        } else {
            Button {
                store.requestDownload(model.id)
            } label: {
                Image(systemName: atCapacity ? "arrow.triangle.2.circlepath" : "arrow.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Theme.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(Circle().stroke(Theme.borderStrong, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .help(atCapacity ? "2 models already installed — tap to swap one out" : "Download")
        }
    }
}
