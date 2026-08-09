import Foundation
import SwiftUI

@MainActor
final class ModelStore: ObservableObject {

    /// Hard cap on how many models may be installed on-device at once.
    static let maxModels = 2

    // MARK: Published state

    @Published var models: [LocalModel] = LocalModel.catalog
    @Published var activeModelId: String?
    @Published var chatHistories: [String: [ChatMessage]] = [:]
    @Published var searchText: String = ""

    @Published var isGenerating: Bool = false
    @Published var tokensPerSecond: Int = 0
    @Published var pulseLevels: [CGFloat] = Array(repeating: 4, count: 9)

    @Published var showSettings: Bool = false
    @Published var temperature: Double = 0.70
    @Published var topP: Double = 0.90
    @Published var contextLength: Double = 4096
    @Published var systemPrompt: String = "You are a helpful, concise assistant running locally on this Mac."

    /// Non-nil id of the model the user is trying to download while at capacity.
    /// Presence of a value drives the swap sheet's `.sheet(item:)` presentation.
    @Published var swapTargetId: String?
    @Published var toastText: String?

    // MARK: Private

    private var downloadTimers: [String: Timer] = [:]
    private var pulseTimer: Timer?
    private var toastTask: Task<Void, Never>?

    // MARK: Derived

    /// Models that currently occupy one of the two on-device slots —
    /// either fully downloaded, or mid-download.
    var occupyingModels: [LocalModel] {
        models.filter { $0.isDownloaded || $0.isDownloading }
    }

    var hasAnyDownloaded: Bool {
        models.contains { $0.isDownloaded }
    }

    var totalStorageGB: Double {
        models.filter { $0.isDownloaded }.reduce(0) { $0 + $1.sizeGB }
    }

    var activeModel: LocalModel? {
        guard let id = activeModelId else { return nil }
        return models.first { $0.id == id }
    }

    var filteredDownloaded: [LocalModel] {
        models.filter { $0.isDownloaded && matchesSearch($0) }
    }

    var filteredAvailable: [LocalModel] {
        models.filter { !$0.isDownloaded && matchesSearch($0) }
    }

    private func matchesSearch(_ m: LocalModel) -> Bool {
        searchText.isEmpty || m.name.localizedCaseInsensitiveContains(searchText)
    }

    // MARK: - Download flow

    /// Entry point for every "Download" tap in the UI. Starts the download
    /// immediately if a slot is free, otherwise opens the swap sheet.
    func requestDownload(_ id: String) {
        guard let model = models.first(where: { $0.id == id }) else { return }
        guard !model.isDownloaded, downloadTimers[id] == nil else { return }

        if occupyingModels.count >= Self.maxModels {
            swapTargetId = id
            return
        }
        startDownload(id)
    }

    func startDownload(_ id: String) {
        guard let idx = models.firstIndex(where: { $0.id == id }) else { return }
        guard downloadTimers[id] == nil, !models[idx].isDownloaded else { return }
        models[idx].progress = 1

        let timer = Timer.scheduledTimer(withTimeInterval: 0.26, repeats: true) { [weak self] timer in
            Task { @MainActor in
                self?.tickDownload(id: id, timer: timer)
            }
        }
        downloadTimers[id] = timer
    }

    private func tickDownload(id: String, timer: Timer) {
        guard let idx = models.firstIndex(where: { $0.id == id }) else {
            timer.invalidate()
            return
        }
        models[idx].progress = min(100, models[idx].progress + Double.random(in: 6...20))

        if models[idx].progress >= 100 {
            models[idx].isDownloaded = true
            timer.invalidate()
            downloadTimers[id] = nil
            showToast("\(models[idx].name) downloaded — ready to use")

            if activeModelId == nil || activeModel?.isDownloaded != true {
                activeModelId = id
            }
        }
    }

    /// Removes a model's local files (simulated) and clears its chat history.
    func removeModel(_ id: String) {
        guard let idx = models.firstIndex(where: { $0.id == id }) else { return }

        downloadTimers[id]?.invalidate()
        downloadTimers[id] = nil

        let name = models[idx].name
        models[idx].isDownloaded = false
        models[idx].progress = 0
        chatHistories[id] = nil

        if activeModelId == id {
            activeModelId = models.first(where: { $0.isDownloaded })?.id
        }
        showToast("\(name) removed")
    }

    /// Called from the swap sheet: removes `removeId` and starts downloading
    /// whichever model triggered the sheet (`swapTargetId`).
    func confirmSwap(remove removeId: String) {
        guard let newId = swapTargetId else { return }
        let newName = models.first(where: { $0.id == newId })?.name ?? "model"
        removeModel(removeId)
        swapTargetId = nil
        startDownload(newId)
        showToast("Swapping in \(newName)…")
    }

    func cancelSwap() {
        swapTargetId = nil
    }

    func setActive(_ id: String) {
        guard let m = models.first(where: { $0.id == id }), m.isDownloaded else { return }
        activeModelId = id
    }

    // MARK: - Chat (simulated streaming — swap in real MLX generation here)

    private static let sampleReplies = [
        "Sure — here's a concise way to think about it: break the problem into smaller steps, verify each one, then combine the results.",
        "Good question. On this Mac, everything runs locally through MLX, so responses stay fast and private with no network round-trip.",
        "Here's a quick example:\n\nlet result = model.generate(prompt: \"Hello\")\nprint(result)\n\nLet me know if you'd like it adapted.",
        "That depends on your context length and quantization — smaller 4-bit models trade a little accuracy for much faster generation on Apple Silicon.",
        "Got it. I'll keep the explanation short: the core idea is caching intermediate states so each new token only needs the latest computation.",
    ]

    func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isGenerating, let id = activeModelId, !trimmed.isEmpty else { return }

        chatHistories[id, default: []].append(ChatMessage(role: .user, text: trimmed))
        chatHistories[id, default: []].append(ChatMessage(role: .assistant, text: "", isStreaming: true))
        let msgIndex = chatHistories[id]!.count - 1

        isGenerating = true
        startPulse()

        let words = Self.sampleReplies.randomElement()!.split(separator: " ").map(String.init)
        var i = 0

        Timer.scheduledTimer(withTimeInterval: 0.055, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self else { return }
                guard i < words.count, self.chatHistories[id] != nil else {
                    timer.invalidate()
                    self.chatHistories[id]?[msgIndex].isStreaming = false
                    self.isGenerating = false
                    self.stopPulse()
                    self.tokensPerSecond = 0
                    return
                }
                let word = words[i]
                self.chatHistories[id]?[msgIndex].text += (i == 0 ? "" : " ") + word
                self.tokensPerSecond = Int.random(in: 55...85)
                i += 1
            }
        }
    }

    private func startPulse() {
        pulseTimer?.invalidate()
        pulseTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pulseLevels = (0..<9).map { _ in CGFloat.random(in: 3...17) }
            }
        }
    }

    private func stopPulse() {
        pulseTimer?.invalidate()
        pulseTimer = nil
        pulseLevels = Array(repeating: 4, count: 9)
    }

    // MARK: - Toast

    func showToast(_ text: String) {
        toastText = text
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled {
                toastText = nil
            }
        }
    }
}
