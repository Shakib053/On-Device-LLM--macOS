import Foundation

struct LocalModel: Identifiable, Equatable {
    let id: String
    let name: String
    let org: String
    let params: String
    let sizeGB: Double
    let quant: String
    let desc: String
    /// The Hugging Face repository ID (e.g. "mlx-community/SmolLM2-135M-Instruct-4bit")
    /// used to download the model via LLMModelFactory.
    let huggingFaceId: String
    var isDownloaded: Bool = false
    /// 0...100. Between 0 and 100 (exclusive) while a download is in flight.
    var progress: Double = 0
    var isRecommended: Bool = false

    var isDownloading: Bool {
        progress > 0 && progress < 100 && !isDownloaded
    }

    var sizeLabel: String {
        sizeGB < 1 ? "\(Int((sizeGB * 1000).rounded())) MB" : String(format: "%.1f GB", sizeGB)
    }

    /// Up to two initials used for the avatar chip, e.g. "Llama 3.2 1B" -> "L3".
    var initials: String {
        let letters = name.split(separator: " ").prefix(2).compactMap { $0.first }
        return String(letters).uppercased()
    }
}

extension LocalModel {
    /// Catalog of small models available on mlx-community (all MLX-format, ready for on-device inference).
    static let catalog: [LocalModel] = [
        LocalModel(
            id: "smol-135",
            name: "SmolLM2 135M Instruct",
            org: "HuggingFace",
            params: "135M",
            sizeGB: 0.1,
            quant: "4-bit",
            desc: "Tiny & fast — great first download",
            huggingFaceId: "mlx-community/SmolLM2-135M-Instruct-4bit",
            isRecommended: true
        ),
        LocalModel(
            id: "qwen-05",
            name: "Qwen2.5 0.5B Instruct",
            org: "Alibaba",
            params: "0.5B",
            sizeGB: 0.3,
            quant: "4-bit",
            desc: "Great for quick replies",
            huggingFaceId: "mlx-community/Qwen2.5-0.5B-Instruct-4bit"
        ),
        LocalModel(
            id: "llama32-1",
            name: "Llama 3.2 1B Instruct",
            org: "Meta",
            params: "1B",
            sizeGB: 0.7,
            quant: "4-bit",
            desc: "Balanced everyday model",
            huggingFaceId: "mlx-community/Llama-3.2-1B-Instruct-4bit"
        ),
        LocalModel(
            id: "gemma2-2",
            name: "Gemma 2 2B Instruct",
            org: "Google",
            params: "2B",
            sizeGB: 1.5,
            quant: "4-bit",
            desc: "Strong reasoning for its size",
            huggingFaceId: "mlx-community/gemma-2-2b-it-4bit"
        ),
        LocalModel(
            id: "phi35",
            name: "Phi-3.5 Mini Instruct",
            org: "Microsoft",
            params: "3.8B",
            sizeGB: 2.2,
            quant: "4-bit",
            desc: "Great at code & math",
            huggingFaceId: "mlx-community/Phi-3.5-mini-instruct-4bit"
        ),
        LocalModel(
            id: "llama32-3",
            name: "Llama 3.2 3B Instruct",
            org: "Meta",
            params: "3B",
            sizeGB: 1.9,
            quant: "4-bit",
            desc: "More capable general model",
            huggingFaceId: "mlx-community/Llama-3.2-3B-Instruct-4bit"
        ),
        LocalModel(
            id: "qwen-15",
            name: "Qwen2.5 1.5B Instruct",
            org: "Alibaba",
            params: "1.5B",
            sizeGB: 0.9,
            quant: "4-bit",
            desc: "Multilingual, fast",
            huggingFaceId: "mlx-community/Qwen2.5-1.5B-Instruct-4bit"
        ),
        LocalModel(
            id: "smol-17",
            name: "SmolLM2 1.7B Instruct",
            org: "HuggingFace",
            params: "1.7B",
            sizeGB: 1.1,
            quant: "4-bit",
            desc: "Efficient chat model",
            huggingFaceId: "mlx-community/SmolLM2-1.7B-Instruct-4bit"
        ),
        LocalModel(
            id: "deepseek-15",
            name: "DeepSeek-R1-Distill 1.5B",
            org: "DeepSeek",
            params: "1.5B",
            sizeGB: 1.0,
            quant: "4-bit",
            desc: "Chain-of-thought reasoning",
            huggingFaceId: "mlx-community/DeepSeek-R1-Distill-Qwen-1.5B-4bit"
        ),
        LocalModel(
            id: "mistral-7",
            name: "Mistral 7B Instruct",
            org: "Mistral AI",
            params: "7B",
            sizeGB: 4.1,
            quant: "4-bit",
            desc: "Larger, needs 8GB+ RAM",
            huggingFaceId: "mlx-community/Mistral-7B-Instruct-v0.3-4bit"
        ),
    ]
}
