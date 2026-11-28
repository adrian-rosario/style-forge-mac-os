import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The one HTTP operation the pattern maker needs, abstracted so the request
/// building can be unit-tested against a fake without a live server.
public protocol HTTPPosting: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPPosting {}

/// Talks to the `pattern-forge` service: POST a region of an image and get back a
/// seamless tile PNG. Pixelation stays local; tiling lives in the service.
public struct PatternForgeClient: Sendable {

    public struct Options: Sendable {
        public var mode: String
        public var blend: Double
        /// Optional wallpaper group (e.g. "p4m"); when set, the service routes to
        /// the symmetry engine instead of a seam engine.
        public var group: String?
        public init(mode: String = "OFFSET", blend: Double = 0.25, group: String? = nil) {
            self.mode = mode
            self.blend = blend
            self.group = group
        }
    }

    public enum ClientError: Error, Equatable {
        case badURL
        case httpStatus(Int)
        case emptyResponse
    }

    private let baseURL: URL
    private let http: HTTPPosting

    public init(baseURL: URL, http: HTTPPosting = URLSession.shared) {
        self.baseURL = baseURL
        self.http = http
    }

    /// POST `image` (PNG) with the crop region + options; return the tile PNG bytes.
    public func makeTile(
        imagePNG: Data, x: Int, y: Int, width: Int, height: Int, options: Options
    ) async throws -> Data {
        guard
            var comps = URLComponents(
                url: baseURL.appendingPathComponent("api/patterns"), resolvingAgainstBaseURL: false)
        else { throw ClientError.badURL }
        var items: [URLQueryItem] = [
            .init(name: "x", value: String(x)),
            .init(name: "y", value: String(y)),
            .init(name: "w", value: String(width)),
            .init(name: "h", value: String(height)),
            .init(name: "mode", value: options.mode),
            .init(name: "blend", value: String(options.blend)),
        ]
        if let group = options.group, !group.isEmpty {
            items.append(.init(name: "group", value: group))
        }
        comps.queryItems = items
        guard let url = comps.url else { throw ClientError.badURL }

        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(
            "multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.multipartBody(imagePNG: imagePNG, boundary: boundary)

        let (data, response) = try await http.data(for: request)
        if let httpResponse = response as? HTTPURLResponse,
            !(200...299).contains(httpResponse.statusCode)
        {
            throw ClientError.httpStatus(httpResponse.statusCode)
        }
        guard !data.isEmpty else { throw ClientError.emptyResponse }
        return data
    }

    /// Synthesize a pattern from parameters only (the pure generators: interlace, knot).
    /// GET /api/generate?w=&h=&<options> → PNG bytes.
    public func generate(width: Int, height: Int, options: [String: String]) async throws -> Data {
        guard
            var comps = URLComponents(
                url: baseURL.appendingPathComponent("api/generate"), resolvingAgainstBaseURL: false)
        else { throw ClientError.badURL }
        var items: [URLQueryItem] = [
            .init(name: "w", value: String(width)),
            .init(name: "h", value: String(height)),
        ]
        for (key, value) in options.sorted(by: { $0.key < $1.key }) {
            items.append(.init(name: key, value: value))
        }
        comps.queryItems = items
        guard let url = comps.url else { throw ClientError.badURL }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        let (data, response) = try await http.data(for: request)
        if let httpResponse = response as? HTTPURLResponse,
            !(200...299).contains(httpResponse.statusCode)
        {
            throw ClientError.httpStatus(httpResponse.statusCode)
        }
        guard !data.isEmpty else { throw ClientError.emptyResponse }
        return data
    }

    /// Which engine the service will use (GET /api/engines → `active`).
    public func activeEngine() async throws -> String {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/engines"))
        request.httpMethod = "GET"
        let (data, response) = try await http.data(for: request)
        if let httpResponse = response as? HTTPURLResponse,
            !(200...299).contains(httpResponse.statusCode)
        {
            throw ClientError.httpStatus(httpResponse.statusCode)
        }
        struct EnginesResponse: Decodable { let active: String }
        return try JSONDecoder().decode(EnginesResponse.self, from: data).active
    }

    /// Build a single-part `multipart/form-data` body carrying the PNG as `image`.
    static func multipartBody(imagePNG: Data, boundary: String) -> Data {
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append(
            "Content-Disposition: form-data; name=\"image\"; filename=\"source.png\"\r\n"
                .data(using: .utf8)!)
        body.append("Content-Type: image/png\r\n\r\n".data(using: .utf8)!)
        body.append(imagePNG)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        return body
    }
}
