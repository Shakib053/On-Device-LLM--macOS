import Foundation
import SwiftUI
import MLXLLM
import MLXLMCommon
import MLXHuggingFace
import HuggingFace
import Tokenizers

// MARK: - Sidebar Tab

enum SidebarTab: String, CaseIterable {
    case models = "Models"
    case chats = "Chats"
}

// MARK: - ModelStore

@MainActor
final class ModelStore: ObservableObject {

    /// Hard cap on how many models may be installed on-device at once.
    static let maxModels = 2

    // MARK: Published state

    @Published var models: [LocalModel] = LocalModel.catalog
    @Published var activeModelId: String?
    @Published var chatHistories: [String: [ChatMessage]] = [:]
    @Published var searchText: String = ""

    // Sidebar tabs & chat sessions
    @Published var sidebarTab: SidebarTab = .models
    @Published var chatSessions: [ChatSession] = []
    @Published var activeChatSessionId: UUID?
    /// When true, tapping a downloaded model in the Models tab creates a new chat.
    @Published var pendingNewChat: Bool = false

    @Published var isGenerating: Bool = false
    @Published var tokensPerSecond: Int = 0
    @Published var pulseLevels: [CGFloat] = Array(repeating: 4, count: 9)

    @Published var showSettings: Bool = false
    @Published var temperature: Double = 0.70
    @Published var topP: Double = 0.90
    @Published var contextLength: Double = 4096
    @Published var systemPrompt: String = "You are a helpful, concise assistant running locally on this Mac."

    /// Non-nil id of the model the user is trying to download while at capacity.
    @Published var swapTargetId: String?
    @Published var toastText: String?

    // MARK: Private

    /// Active download tasks keyed by model ID.
    private var downloadTasks: [String: Task<Void, Never>] = [:]

    /// The currently loaded MLX model container. Only one model is held in memory at a time.
    private var modelContainer: ModelContainer?
    /// ID of the model whose weights are currently loaded into modelContainer.
    private var loadedModelId: String?

    /// Background model-load task (fires when the user taps a downloaded model in the sidebar).
    private var loadTask: Task<Void, Never>?
    /// Active text-generation task.
    private var generationTask: Task<Void, Never>?

    private var pulseTimer: Timer?
    private var toastTask: Task<Void, Never>?

    // MARK: Init — restore persisted download state

    init() {
        restoreDownloadedState()
    }

    /// Check which models are already on disk and mark them as downloaded
    /// so the UI reflects reality after an app restart.
    private func restoreDownloadedState() {
        let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let hubModelsDir = docsURL
            .appendingPathComponent("huggingface")
            .appendingPathComponent("models")

        for i in models.indices {
            let repoFolder = models[i].huggingFaceId
                .replacingOccurrences(of: "/", with: "--")
            let modelDir = hubModelsDir.appendingPathComponent(repoFolder)

            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: modelDir.path, isDirectory: &isDir),
                  isDir.boolValue
            else { continue }

            // Confirm there's at least one .safetensors file (complete download)
            let contents = (try? FileManager.default.contentsOfDirectory(atPath: modelDir.path)) ?? []
            if contents.contains(where: { $0.hasSuffix(".safetensors") }) {
                models[i].isDownloaded = true
                models[i].progress = 100
            }
        }

        // Auto-select the first downloaded model, if any
        activeModelId = models.first(where: { $0.isDownloaded })?.id
        if let id = activeModelId {
            scheduleLoad(id)
        }
    }

    // MARK: Derived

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

    // MARK: - Chat Sessions

    var activeChatSession: ChatSession? {
        guard let id = activeChatSessionId else { return nil }
        return chatSessions.first { $0.id == id }
    }

    /// Switches to the Models tab and prepares to create a new chat on model selection.
    func createNewChat() {
        sidebarTab = .models
        activeChatSessionId = nil
        pendingNewChat = true
    }

    /// Called when the user taps a downloaded model while `pendingNewChat` is true.
    func startChatWithModel(_ modelId: String) {
        guard let model = models.first(where: { $0.id == modelId }), model.isDownloaded else { return }
        let session = ChatSession(title: "Chat with \(model.name)", modelId: modelId)
        chatSessions.insert(session, at: 0)
        activeChatSessionId = session.id
        pendingNewChat = false
        sidebarTab = .chats
        setActive(modelId)
    }

    /// Switches to an existing chat session.
    func selectChat(_ sessionId: UUID) {
        activeChatSessionId = sessionId
        pendingNewChat = false
        if let session = chatSessions.first(where: { $0.id == sessionId }) {
            setActive(session.modelId)
        }
    }

    /// Deletes a chat session.
    func deleteChat(_ sessionId: UUID) {
        chatSessions.removeAll { $0.id == sessionId }
        if activeChatSessionId == sessionId {
            activeChatSessionId = chatSessions.first?.id
        }
    }

    // MARK: - Download flow

    /// Entry point for every "Download" tap in the UI.
    func requestDownload(_ id: String) {
        guard let model = models.first(where: { $0.id == id }) else { return }
        guard !model.isDownloaded, downloadTasks[id] == nil else { return }

        if occupyingModels.count >= Self.maxModels {
            swapTargetId = id
            return
        }
        startDownload(id)
    }

    /// Begins a real download of the model from HuggingFace via LLMModelFactory.
    func startDownload(_ id: String) {
        guard let idx = models.firstIndex(where: { $0.id == id }) else { return }
        guard downloadTasks[id] == nil, !models[idx].isDownloaded else { return }

        let hfId = models[idx].huggingFaceId
        // Show progress immediately so the spinner appears without delay
        models[idx].progress = 1

        let task = Task { [weak self] in
            guard let self else { return }
            do {
                let config = ModelConfiguration(id: hfId)

                // loadContainer downloads model weights from HuggingFace and calls
                // the progress handler as individual files are fetched.
                let container = try await #huggingFaceLoadModelContainer(configuration: config) { progress in
                    Task { @MainActor [weak self] in
                        guard let self,
                              let idx = self.models.firstIndex(where: { $0.id == id })
                        else { return }
                        // Cap at 99 — we flip to 100 only after the download fully completes
                        let pct = min(99.0, progress.fractionCompleted * 100.0)
                        if pct > self.models[idx].progress {
                            self.models[idx].progress = pct
                        }
                    }
                }

                // ── Download complete ──
                await MainActor.run { [weak self] in
                    guard let self,
                          let idx = self.models.firstIndex(where: { $0.id == id })
                    else { return }
                    self.models[idx].isDownloaded = true
                    self.models[idx].progress = 100
                    self.downloadTasks.removeValue(forKey: id)
                    self.showToast("\(self.models[idx].name) downloaded — ready to use")

                    // Auto-select if nothing is active yet
                    if self.activeModelId == nil {
                        self.activeModelId = id
                        self.modelContainer = container
                        self.loadedModelId = id
                    }
                }

            } catch is CancellationError {
                await MainActor.run { [weak self] in
                    guard let self,
                          let idx = self.models.firstIndex(where: { $0.id == id })
                    else { return }
                    self.models[idx].progress = 0
                    self.downloadTasks.removeValue(forKey: id)
                }
            } catch {
                await MainActor.run { [weak self] in
                    guard let self,
                          let idx = self.models.firstIndex(where: { $0.id == id })
                    else { return }
                    self.models[idx].progress = 0
                    self.downloadTasks.removeValue(forKey: id)
                    self.showToast("Download failed: \(error.localizedDescription)")
                }
            }
        }

        downloadTasks[id] = task
    }

    /// Cancels an in-progress download and resets the model's progress.
    func cancelDownload(_ id: String) {
        downloadTasks[id]?.cancel()
        downloadTasks.removeValue(forKey: id)
        if let idx = models.firstIndex(where: { $0.id == id }) {
            models[idx].progress = 0
        }
    }

    /// Removes a model's local files from disk and clears its chat history.
    func removeModel(_ id: String) {
        guard let idx = models.firstIndex(where: { $0.id == id }) else { return }

        // Cancel any in-flight download first
        cancelDownload(id)

        // Unload from memory if this is the currently active model
        if loadedModelId == id {
            modelContainer = nil
            loadedModelId = nil
        }
        loadTask?.cancel()
        loadTask = nil

        let name = models[idx].name
        let hfId = models[idx].huggingFaceId

        models[idx].isDownloaded = false
        models[idx].progress = 0
        chatHistories[id] = nil

        if activeModelId == id {
            activeModelId = models.first(where: { $0.isDownloaded && $0.id != id })?.id
            if let newId = activeModelId { scheduleLoad(newId) }
        }

        // Actually delete the downloaded files from disk
        Task.detached {
            let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            // HuggingFace Hub stores models at: Documents/huggingface/models/{org}--{repo}
            let repoFolder = hfId.replacingOccurrences(of: "/", with: "--")
            let modelDir = docsURL
                .appendingPathComponent("huggingface")
                .appendingPathComponent("models")
                .appendingPathComponent(repoFolder)
            try? FileManager.default.removeItem(at: modelDir)
        }

        showToast("\(name) removed")
    }

    /// Called from the swap sheet: removes `removeId` and starts downloading `swapTargetId`.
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

    /// Switches the active model. If the model isn't loaded yet, loads it in the background.
    func setActive(_ id: String) {
        guard let m = models.first(where: { $0.id == id }), m.isDownloaded else { return }
        activeModelId = id

        // Nothing to do if this model is already the one in memory
        guard loadedModelId != id else { return }

        scheduleLoad(id)
    }

    /// Cancels any existing load task and starts loading model `id` into memory.
    private func scheduleLoad(_ id: String) {
        guard let m = models.first(where: { $0.id == id }), m.isDownloaded else { return }
        loadTask?.cancel()
        // Unload previous model to free unified memory
        modelContainer = nil
        loadedModelId = nil

        let hfId = m.huggingFaceId

        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let config = ModelConfiguration(id: hfId)
                // loadContainer is cheap when files are already on disk — it just memory-maps them
                let container = try await #huggingFaceLoadModelContainer(configuration: config) { _ in }

                await MainActor.run { [weak self] in
                    guard let self else { return }
                    self.modelContainer = container
                    self.loadedModelId = id
                }
            } catch is CancellationError {
                // Another model was selected; ignore
            } catch {
                await MainActor.run { [weak self] in
                    self?.showToast("Failed to load model: \(error.localizedDescription)")
                }
            }
        }
    }

    // MARK: - Chat — real MLX streaming inference

    func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isGenerating, activeModelId != nil, !trimmed.isEmpty else { return }
        guard let container = modelContainer else {
            showToast("Model is loading — please wait a moment")
            return
        }
        guard let sessionIndex = chatSessions.firstIndex(where: { $0.id == activeChatSessionId }) else {
            showToast("No active chat — tap \"New Chat\" to start one")
            return
        }

        chatSessions[sessionIndex].messages.append(ChatMessage(role: .user, text: trimmed))
        chatSessions[sessionIndex].messages.append(ChatMessage(role: .assistant, text: "", isStreaming: true))
        let msgIndex = chatSessions[sessionIndex].messages.count - 1

        isGenerating = true
        startPulse()

        // Capture generation parameters here on the MainActor before leaving it
        let sysPmt   = systemPrompt
        let temp     = Float(temperature)
        let topPVal  = Float(topP)
        let maxToks  = Int(contextLength)

        generationTask = Task { [weak self] in
            guard let self else { return }
            do {
                // Build the chat messages array and wrap in UserInput
                let messages: [MLXLMCommon.Message] = [
                    ["role": "system", "content": sysPmt],
                    ["role": "user",   "content": trimmed],
                ]
                let userInput = UserInput(messages: messages)
                let params    = GenerateParameters(temperature: temp, topP: topPVal)

                // Tokenize inside the container's serial context
                let lmInput = try await container.prepare(input: userInput)

                // Stream generation via the modern AsyncStream<Generation> API
                let stream = try await container.generate(input: lmInput, parameters: params)

                var totalTokens = 0
                for await generation in stream {
                    if Task.isCancelled { break }
                    switch generation {
                    case .chunk(let newText):
                        totalTokens += 1   // each yielded chunk ≈ 1 decoded token
                        await MainActor.run { [weak self] in
                            guard let self else { return }
                            if let idx = self.chatSessions.firstIndex(where: { $0.id == self.activeChatSessionId }) {
                                self.chatSessions[idx].messages[msgIndex].text += newText
                            }
                        }
                        if totalTokens >= maxToks { break }
                    case .info(let info):
                        // Library-calculated tokens/sec — more accurate than hand-timing
                        let tps = Int(info.tokensPerSecond)
                        await MainActor.run { [weak self] in
                            self?.tokensPerSecond = tps
                        }
                    default:
                        break
                    }
                }
            } catch is CancellationError {
                // User navigated away; clean up silently
            } catch {
                await MainActor.run { [weak self] in
                    self?.showToast("Generation error: \(error.localizedDescription)")
                }
            }

            // ── Generation complete ──
            await MainActor.run { [weak self] in
                guard let self else { return }
                if let idx = self.chatSessions.firstIndex(where: { $0.id == self.activeChatSessionId }) {
                    self.chatSessions[idx].messages[msgIndex].isStreaming = false
                }
                self.isGenerating = false
                self.stopPulse()
                self.tokensPerSecond = 0
            }
        }
    }

    /// Cancels the in-flight generation. The generation task's own cleanup
    /// resets `isGenerating`, stops the pulse meter, and finalizes the
    /// partial assistant message.
    func stopGeneration() {
        generationTask?.cancel()
    }

    // MARK: - Pulse animation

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
