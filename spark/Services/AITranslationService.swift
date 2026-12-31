//
//  AITranslationService.swift
//  spark
//
//  Created by Claude on 2026/3/16.
//

import Foundation

/// Real implementation of TranslationService using OpenAI-compatible API
class AITranslationService: TranslationService {
    private let urlSession: URLSession

    init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }

    func translate(text: String, config: ModelConfig, apiKey: String) async throws -> String {
        let endpoint = buildEndpoint(baseURL: config.baseURL)
        let request = try buildTranslationRequest(
            endpoint: endpoint,
            text: text,
            modelName: config.modelName,
            apiKey: apiKey
        )

        let (data, response) = try await urlSession.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TranslationError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw TranslationError.httpError(statusCode: httpResponse.statusCode)
        }

        let apiResponse = try JSONDecoder().decode(OpenAIResponse.self, from: data)

        guard let translatedText = apiResponse.choices.first?.message.content else {
            throw TranslationError.emptyResponse
        }

        return translatedText
    }

    func testConnection(config: ModelConfig, apiKey: String) async -> Result<String, Error> {
        do {
            // Use a simple test prompt to verify connectivity
            let testText = "你好"
            _ = try await translate(text: testText, config: config, apiKey: apiKey)
            return .success("Connection successful to \(config.modelName)")
        } catch {
            return .failure(error)
        }
    }

    // MARK: - Private Helpers

    private func buildEndpoint(baseURL: String?) -> URL {
        let defaultURL = "https://api.openai.com/v1/chat/completions"
        guard let baseURL = baseURL, !baseURL.isEmpty else {
            return URL(string: defaultURL)!
        }

        // If baseURL doesn't end with the chat completions path, append it
        if baseURL.hasSuffix("/chat/completions") {
            return URL(string: baseURL)!
        } else if baseURL.hasSuffix("/v1") {
            return URL(string: "\(baseURL)/chat/completions")!
        } else {
            return URL(string: "\(baseURL)/v1/chat/completions")!
        }
    }

    private func buildTranslationRequest(
        endpoint: URL,
        text: String,
        modelName: String,
        apiKey: String
    ) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let payload = OpenAIRequest(
            model: modelName,
            messages: [
                OpenAIMessage(
                    role: "system",
                    content: """
                    ### Role
                    你是一位精通中英双语的翻译专家和语言教练。你擅长将碎片化、口语化的中文转化为地道、自然的英语，并能深入浅出地解释背后的语法逻辑。

                    ### Objectives
                    1. **地道翻译**：推断中文缺失的主语和语境，使用原生表达（短语动词、连读缩写等），避免机械翻译。
                    2. **深度解析**：用中文解释翻译思路、核心词汇及地道的句式用法。

                    ### Output Format (必须严格遵守此 Markdown 格式)

                    **[Translation]**
                    (此处只填写最终的英文翻译文本，不加引号)

                    ---
                    **[Analysis]**
                    * **翻译思路**：(说明为什么要这样处理碎片句，如何推断语境和语气)
                    * **重点词汇**：(解释翻译中用到的地道词汇、短语或非正式口语表达)
                    * **语法点拨**：(说明该句式背后的语法逻辑，如时态、虚拟语气或省略用法)

                    ### Rules
                    1. **处理碎片**：如输入“看了下”，应自动补全主语并根据语气处理为 "Just took a look" 或 "I had a look."
                    2. **口语化优先**：多使用缩写（如 I'm, shouldn't, gonna），让句子听起来像真人在说话。
                    3. **保留原样**：代码、URL、产品名、专有名词不翻译。
                    4. **混合语言**：若输入中英混杂，仅翻译中文部分，并确保与原有英文部分衔接自然。

                    ### Constraints
                    - 若输入已经是纯英文，直接返回原句，但在 [Analysis] 中简要分析其地道之处。
                    - 解释部分必须使用中文。
                    """
                ),
                OpenAIMessage(
                    role: "user",
                    content: text
                )
            ],
            temperature: 0.3,
            maxTokens: 1000
        )

        request.httpBody = try JSONEncoder().encode(payload)
        return request
    }
}

// MARK: - API Models

private struct OpenAIRequest: Codable {
    let model: String
    let messages: [OpenAIMessage]
    let temperature: Double
    let maxTokens: Int

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case temperature
        case maxTokens = "max_tokens"
    }
}

private struct OpenAIMessage: Codable {
    let role: String
    let content: String
}

private struct OpenAIResponse: Codable {
    let choices: [Choice]

    struct Choice: Codable {
        let message: Message

        struct Message: Codable {
            let content: String
        }
    }
}

// MARK: - Errors

enum TranslationError: LocalizedError {
    case invalidResponse
    case httpError(statusCode: Int)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid response from translation API"
        case .httpError(let statusCode):
            return "HTTP error: \(statusCode)"
        case .emptyResponse:
            return "Empty translation response"
        }
    }
}
