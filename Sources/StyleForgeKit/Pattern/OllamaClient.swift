import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A source of theme-driven palette drafts. Abstracted so the app wires in the real local model in
/// production and a fake in tests — no network needed to exercise the Generate pane's flow.
public protocol ThemePaletteSource: Sendable {
    /// Propose palettes for a free-text theme (e.g. "autumn woodland"). The returned values are
    /// already validated: callers render them directly.
    func palettes(theme: String) async throws -> [GeneratedPalette]
}

/// Talks to a **local** Ollama (`http://localhost:11434` by default — nothing leaves the machine):
/// POST `/api/chat` with `format: "json"`, `stream: false` and a low temperature, asking for a
/// small JSON array of two-tone palettes. The model only drafts; the response is run through
/// `PaletteResponseParser`, which decides what (if anything) survives. An unreachable server or a
/// junk answer surfaces as a thrown error / empty list, never a bad render.
public struct OllamaClient: ThemePaletteSource {

    public struct Configuration: Sendable {
        /// Base URL of the local Ollama server.
        public var baseURL: URL
        /// Model name — a small, fast text model is plenty for colors.
        public var model: String
        /// Low by default for repeatable-ish palettes.
        public var temperature: Double
        /// How many palettes to ask for (and keep, capped at `PaletteResponseParser.maxCount`).
        public var count: Int

        public init(
            baseURL: URL = URL(string: "http://localhost:11434")!,
            model: String = "llama3.2",
            temperature: Double = 0.2,
            count: Int = 6
        ) {
            self.baseURL = baseURL
            self.model = model
            self.temperature = temperature
            self.count = count
        }
    }

    public enum ClientError: Error, Equatable {
        case badURL
        case httpStatus(Int)
        case emptyResponse
    }

    private let config: Configuration
    private let http: HTTPPosting

    public init(configuration: Configuration = .init(), http: HTTPPosting = URLSession.shared) {
        self.config = configuration
        self.http = http
    }

    public func palettes(theme: String) async throws -> [GeneratedPalette] {
        let url = config.baseURL.appendingPathComponent("api/chat")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(chatRequest(theme: theme))

        let (data, response) = try await http.data(for: request)
        if let httpResponse = response as? HTTPURLResponse,
            !(200...299).contains(httpResponse.statusCode)
        {
            throw ClientError.httpStatus(httpResponse.statusCode)
        }
        guard !data.isEmpty else { throw ClientError.emptyResponse }

        // Ollama returns the model's answer as a JSON string in `message.content`; the palette
        // array lives inside that string. If the envelope itself doesn't decode, treat it as no
        // usable result rather than throwing.
        guard let decoded = try? JSONDecoder().decode(ChatResponse.self, from: data) else {
            return []
        }
        return PaletteResponseParser.parse(decoded.message.content, limit: config.count)
    }

    private func chatRequest(theme: String) -> ChatRequest {
        let n = min(max(config.count, 1), PaletteResponseParser.maxCount)
        // The theme is the only free text and it rides in the user turn as data, not instructions.
        let prompt = """
            Suggest \(n) two-tone color palettes for the theme "\(theme)".
            Return ONLY a JSON array, no prose, of objects with exactly these keys:
            [{"name": "short label", "fg": "#RRGGBB", "bg": "#RRGGBB"}]
            "fg" is a dark ink/strand color and "bg" is a light paper color with strong contrast
            between them. Use six-digit hex colors. Return nothing but the JSON array.
            """
        return ChatRequest(
            model: config.model,
            messages: [.init(role: "user", content: prompt)],
            stream: false,
            format: "json",
            options: .init(temperature: config.temperature))
    }

    // MARK: - Wire types

    private struct ChatRequest: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }
        struct Options: Encodable {
            let temperature: Double
        }
        let model: String
        let messages: [Message]
        let stream: Bool
        let format: String
        let options: Options
    }

    private struct ChatResponse: Decodable {
        struct Message: Decodable {
            let content: String
        }
        let message: Message
    }
}
