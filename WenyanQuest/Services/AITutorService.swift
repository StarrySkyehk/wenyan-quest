import Foundation

enum AITutorError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case badResponse(statusCode: Int, message: String)
    case emptyResponse
    case network(String)

    var errorDescription: String? {
        let mode = ProgressStore.shared.scriptMode
        let raw: String
        switch self {
        case .missingAPIKey:
            raw = "尚未設定 AI API 金鑰。請前往「我的 → 設定 → AI 導師」輸入你自己的金鑰。"
        case .invalidURL:
            raw = "API 網址格式不正確，請檢查設定中的 Base URL。"
        case let .badResponse(statusCode, message):
            raw = "AI 服務回應錯誤（HTTP \(statusCode)）：\(message)"
        case .emptyResponse:
            raw = "AI 未回傳任何內容，請稍後再試。"
        case let .network(detail):
            raw = "網路連線失敗：\(detail)"
        }
        return raw.localizedScript(mode)
    }
}

final class AITutorService {
    static let shared = AITutorService()

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 45
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }

    var isConfigured: Bool {
        guard let key = KeychainService.read(key: KeychainService.aiAPIKeyName) else {
            return false
        }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func ask(prompt: String, systemPrompt: String) async throws -> String {
        guard let rawKey = KeychainService.read(key: KeychainService.aiAPIKeyName)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !rawKey.isEmpty else {
            throw AITutorError.missingAPIKey
        }

        let store = ProgressStore.shared
        let provider = store.aiProvider
        let baseURL = store.aiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = store.aiModel.trimmingCharacters(in: .whitespacesAndNewlines)

        let effectiveBase = baseURL.isEmpty ? provider.defaultBaseURL : baseURL
        let effectiveModel = model.isEmpty ? provider.defaultModel : model

        switch provider {
        case .openAICompatible:
            return try await callOpenAICompatible(
                baseURL: effectiveBase,
                model: effectiveModel,
                apiKey: rawKey,
                systemPrompt: systemPrompt,
                userPrompt: prompt
            )
        case .gemini:
            return try await callGemini(
                baseURL: effectiveBase,
                model: effectiveModel,
                apiKey: rawKey,
                systemPrompt: systemPrompt,
                userPrompt: prompt
            )
        }
    }

    func testConnection() async throws -> String {
        try await ask(
            prompt: "請用一句繁體中文簡單打招呼，並確認你已準備好輔導 HKDSE 文言文。",
            systemPrompt: "你是親切的香港 DSE 中文科 AI 導師，回答精簡友善。"
        )
    }

    // MARK: - OpenAI-Compatible Provider

    private func callOpenAICompatible(
        baseURL: String,
        model: String,
        apiKey: String,
        systemPrompt: String,
        userPrompt: String
    ) async throws -> String {
        let trimmed = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        let endpointString: String
        if trimmed.hasSuffix("/chat/completions") {
            endpointString = trimmed
        } else {
            endpointString = "\(trimmed)/chat/completions"
        }

        guard let url = URL(string: endpointString), url.scheme?.hasPrefix("http") == true else {
            throw AITutorError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": model,
            "temperature": 0.4,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await performRequest(request)
        try validateHTTP(response: response, data: data)

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw AITutorError.emptyResponse
        }
        let cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw AITutorError.emptyResponse }
        return cleaned
    }

    // MARK: - Google Gemini Native Provider

    private func callGemini(
        baseURL: String,
        model: String,
        apiKey: String,
        systemPrompt: String,
        userPrompt: String
    ) async throws -> String {
        let trimmed = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        let encodedModel = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? model
        let encodedKey = apiKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? apiKey
        let endpointString = "\(trimmed)/v1beta/models/\(encodedModel):generateContent?key=\(encodedKey)"

        guard let url = URL(string: endpointString), url.scheme?.hasPrefix("http") == true else {
            throw AITutorError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": [
                [
                    "role": "user",
                    "parts": [["text": userPrompt]]
                ]
            ],
            "generationConfig": [
                "temperature": 0.4
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await performRequest(request)
        try validateHTTP(response: response, data: data)

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else {
            throw AITutorError.emptyResponse
        }

        let joined = parts.compactMap { $0["text"] as? String }.joined().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !joined.isEmpty else { throw AITutorError.emptyResponse }
        return joined
    }

    // MARK: - Helpers

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw AITutorError.network(error.localizedDescription)
        }
    }

    private func validateHTTP(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else {
            throw AITutorError.badResponse(statusCode: 0, message: "無效的伺服器回應")
        }
        guard (200...299).contains(http.statusCode) else {
            let serverMsg: String
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errObj = json["error"] as? [String: Any],
               let msg = errObj["message"] as? String {
                serverMsg = msg
            } else {
                serverMsg = String(data: data.prefix(240), encoding: .utf8) ?? "未知錯誤"
            }
            throw AITutorError.badResponse(statusCode: http.statusCode, message: serverMsg)
        }
    }
}
