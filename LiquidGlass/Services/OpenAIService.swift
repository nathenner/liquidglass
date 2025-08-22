import Foundation
import AppKit

@available(macOS 13.0, *)
@MainActor
public class OpenAIService: ObservableObject {
    private let apiClient: APIClient
    private let apiKey: String
    
    @Published public var isProcessing = false
    @Published public var lastError: Error?
    
    private let maxImageSize: Int = 20 * 1024 * 1024
    private let supportedModels = ["gpt-4o", "gpt-4o-mini", "gpt-4-turbo"]
    
    public init(apiKey: String) {
        self.apiKey = apiKey
        self.apiClient = APIClient(
            baseURL: URL(string: "https://api.openai.com/v1/")!,
            retryPolicy: APIClient.RetryPolicy(
                maxAttempts: 3,
                initialDelay: 2.0,
                maxDelay: 30.0,
                multiplier: 2.0
            )
        )
    }
    
    public func analyzeImage(
        _ image: NSImage,
        prompt: String? = nil,
        model: String = "gpt-4o-mini",
        maxTokens: Int = 500
    ) async throws -> VisionResponse {
        isProcessing = true
        defer { isProcessing = false }
        
        guard supportedModels.contains(model) else {
            throw VisionError.unsupportedModel(model)
        }
        
        let base64Image = try prepareImageForAPI(image)
        
        let systemPrompt = """
        You are a helpful assistant that analyzes images and provides clear, concise descriptions.
        Focus on the main content and any text present in the image.
        """
        
        let userPrompt = prompt ?? "What's in this image? If there's text, please extract it."
        
        let requestBody = VisionRequest(
            model: model,
            messages: [
                Message(
                    role: "system",
                    content: [.text(systemPrompt)]
                ),
                Message(
                    role: "user",
                    content: [
                        .text(userPrompt),
                        .imageUrl(ImageURL(url: "data:image/jpeg;base64,\(base64Image)"))
                    ]
                )
            ],
            maxTokens: maxTokens,
            temperature: 0.2
        )
        
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let body = try encoder.encode(requestBody)
        
        let headers = [
            "Authorization": "Bearer \(apiKey)",
            "Content-Type": "application/json"
        ]
        
        do {
            let response = try await apiClient.request(
                "chat/completions",
                method: .post,
                headers: headers,
                body: body,
                responseType: VisionResponse.self
            )
            
            lastError = nil
            return response
        } catch {
            lastError = error
            throw error
        }
    }
    
    public func analyzeImageStream(
        _ image: NSImage,
        prompt: String? = nil,
        model: String = "gpt-4o-mini",
        maxTokens: Int = 500,
        onChunk: @escaping (String) -> Void
    ) async throws {
        isProcessing = true
        defer { isProcessing = false }
        
        guard supportedModels.contains(model) else {
            throw VisionError.unsupportedModel(model)
        }
        
        let base64Image = try prepareImageForAPI(image)
        
        let systemPrompt = """
        You are a helpful assistant that analyzes images and provides clear, concise descriptions.
        Focus on the main content and any text present in the image.
        """
        
        let userPrompt = prompt ?? "What's in this image? If there's text, please extract it."
        
        let requestBody = StreamingVisionRequest(
            model: model,
            messages: [
                Message(
                    role: "system",
                    content: [.text(systemPrompt)]
                ),
                Message(
                    role: "user",
                    content: [
                        .text(userPrompt),
                        .imageUrl(ImageURL(url: "data:image/jpeg;base64,\(base64Image)"))
                    ]
                )
            ],
            maxTokens: maxTokens,
            temperature: 0.2,
            stream: true
        )
        
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let body = try encoder.encode(requestBody)
        
        let headers = [
            "Authorization": "Bearer \(apiKey)",
            "Content-Type": "application/json"
        ]
        
        let (data, response) = try await apiClient.requestRaw(
            "chat/completions",
            method: .post,
            headers: headers,
            body: body
        )
        
        guard response.statusCode == 200 else {
            throw VisionError.apiError("Unexpected status code: \(response.statusCode)")
        }
        
        try await parseStreamingResponse(data: data, onChunk: onChunk)
    }
    
    private func prepareImageForAPI(_ image: NSImage) throws -> String {
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData) else {
            throw VisionError.imageProcessingFailed
        }
        
        var compressionQuality: CGFloat = 0.9
        var imageData: Data?
        
        repeat {
            imageData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: compressionQuality])
            compressionQuality -= 0.1
        } while (imageData?.count ?? 0) > maxImageSize && compressionQuality > 0.1
        
        guard let finalData = imageData else {
            throw VisionError.imageProcessingFailed
        }
        
        if finalData.count > maxImageSize {
            throw VisionError.imageTooLarge
        }
        
        return finalData.base64EncodedString()
    }
    
    private func parseStreamingResponse(data: Data, onChunk: @escaping (String) -> Void) async throws {
        let lines = String(data: data, encoding: .utf8)?.components(separatedBy: "\n") ?? []
        
        for line in lines {
            if line.hasPrefix("data: ") {
                let jsonString = String(line.dropFirst(6))
                
                if jsonString == "[DONE]" {
                    break
                }
                
                if let data = jsonString.data(using: .utf8),
                   let chunk = try? JSONDecoder().decode(StreamChunk.self, from: data),
                   let content = chunk.choices.first?.delta.content {
                    onChunk(content)
                }
            }
        }
    }
    
    public enum VisionError: LocalizedError {
        case imageProcessingFailed
        case imageTooLarge
        case unsupportedModel(String)
        case apiError(String)
        
        public var errorDescription: String? {
            switch self {
            case .imageProcessingFailed:
                return "Failed to process image"
            case .imageTooLarge:
                return "Image is too large (max 20MB)"
            case .unsupportedModel(let model):
                return "Unsupported model: \(model)"
            case .apiError(let message):
                return "API Error: \(message)"
            }
        }
    }
}

public struct VisionRequest: Codable {
    let model: String
    let messages: [Message]
    let maxTokens: Int
    let temperature: Double
}

public struct StreamingVisionRequest: Codable {
    let model: String
    let messages: [Message]
    let maxTokens: Int
    let temperature: Double
    let stream: Bool
}

public struct Message: Codable {
    let role: String
    let content: [ContentItem]
}

public enum ContentItem: Codable {
    case text(String)
    case imageUrl(ImageURL)
    
    private enum CodingKeys: String, CodingKey {
        case type
        case text
        case imageUrl
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch self {
        case .text(let text):
            try container.encode("text", forKey: .type)
            try container.encode(text, forKey: .text)
        case .imageUrl(let imageURL):
            try container.encode("image_url", forKey: .type)
            try container.encode(imageURL, forKey: .imageUrl)
        }
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        
        switch type {
        case "text":
            let text = try container.decode(String.self, forKey: .text)
            self = .text(text)
        case "image_url":
            let imageURL = try container.decode(ImageURL.self, forKey: .imageUrl)
            self = .imageUrl(imageURL)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unknown content type")
        }
    }
}

public struct ImageURL: Codable {
    let url: String
    let detail: String
    
    init(url: String, detail: String = "auto") {
        self.url = url
        self.detail = detail
    }
}

public struct VisionResponse: Codable {
    public let id: String
    public let object: String
    public let created: Int
    public let model: String
    public let choices: [Choice]
    public let usage: Usage?
    
    public struct Choice: Codable {
        public let index: Int
        public let message: ResponseMessage
        public let finishReason: String?
    }
    
    public struct ResponseMessage: Codable {
        public let role: String
        public let content: String
    }
    
    public struct Usage: Codable {
        public let promptTokens: Int
        public let completionTokens: Int
        public let totalTokens: Int
    }
    
    public var content: String? {
        choices.first?.message.content
    }
}

struct StreamChunk: Codable {
    let choices: [StreamChoice]
    
    struct StreamChoice: Codable {
        let delta: Delta
        
        struct Delta: Codable {
            let content: String?
        }
    }
}