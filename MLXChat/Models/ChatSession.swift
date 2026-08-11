import Foundation

struct ChatSession: Identifiable {
    let id = UUID()
    var title: String
    var modelId: String
    var messages: [ChatMessage]
    let createdAt: Date

    init(title: String, modelId: String, messages: [ChatMessage] = [], createdAt: Date = .now) {
        self.title = title
        self.modelId = modelId
        self.messages = messages
        self.createdAt = createdAt
    }
}
