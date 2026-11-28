import Foundation
import Testing

@testable import StyleForgeKit

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

private final class FakeHTTP: HTTPPosting, @unchecked Sendable {
    var captured: URLRequest?
    let result: (Data, URLResponse)
    init(result: (Data, URLResponse)) { self.result = result }
    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        captured = request
        return result
    }
}

@Suite struct PatternForgeClientTests {

    private func response(_ data: Data, _ status: Int) -> (Data, URLResponse) {
        (
            data,
            HTTPURLResponse(
                url: URL(string: "http://localhost:8080")!, statusCode: status,
                httpVersion: nil, headerFields: nil)!
        )
    }

    @Test func buildsRegionQueryAndMultipartBody() async throws {
        let png = Data([0x89, 0x50, 0x4E, 0x47])
        let fake = FakeHTTP(result: response(Data([9, 9]), 200))
        let client = PatternForgeClient(baseURL: URL(string: "http://localhost:8080")!, http: fake)

        let out = try await client.makeTile(
            imagePNG: png, x: 4, y: 5, width: 16, height: 24,
            options: .init(mode: "MIRROR", blend: 0.3))

        #expect(out == Data([9, 9]))
        let request = try #require(fake.captured)
        #expect(request.httpMethod == "POST")

        let url = try #require(request.url?.absoluteString)
        #expect(url.contains("x=4"))
        #expect(url.contains("y=5"))
        #expect(url.contains("w=16"))
        #expect(url.contains("h=24"))
        #expect(url.contains("mode=MIRROR"))

        let contentType = try #require(request.value(forHTTPHeaderField: "Content-Type"))
        #expect(contentType.hasPrefix("multipart/form-data; boundary="))

        let body = try #require(request.httpBody)
        #expect(body.range(of: png) != nil, "the image bytes must be in the multipart body")
    }

    @Test func appendsGroupOnlyWhenSet() async throws {
        let withGroup = FakeHTTP(result: response(Data([1]), 200))
        let client1 = PatternForgeClient(baseURL: URL(string: "http://localhost:8080")!, http: withGroup)
        _ = try await client1.makeTile(
            imagePNG: Data([1]), x: 0, y: 0, width: 8, height: 8,
            options: .init(mode: "OFFSET", blend: 0.25, group: "p4m"))
        #expect(withGroup.captured?.url?.absoluteString.contains("group=p4m") == true)

        let noGroup = FakeHTTP(result: response(Data([1]), 200))
        let client2 = PatternForgeClient(baseURL: URL(string: "http://localhost:8080")!, http: noGroup)
        _ = try await client2.makeTile(
            imagePNG: Data([1]), x: 0, y: 0, width: 8, height: 8, options: .init())
        #expect(noGroup.captured?.url?.absoluteString.contains("group=") == false)
    }

    @Test func parsesActiveEngine() async throws {
        let json = Data(#"{"active":"sauce-seamless","available":["sauce-seamless","basic-offset"]}"#.utf8)
        let fake = FakeHTTP(result: response(json, 200))
        let client = PatternForgeClient(baseURL: URL(string: "http://localhost:8080")!, http: fake)
        let engine = try await client.activeEngine()
        #expect(engine == "sauce-seamless")
        #expect(fake.captured?.url?.absoluteString.contains("api/engines") == true)
    }

    @Test func generateBuildsQueryFromOptions() async throws {
        let fake = FakeHTTP(result: response(Data([7]), 200))
        let client = PatternForgeClient(baseURL: URL(string: "http://localhost:8080")!, http: fake)
        let out = try await client.generate(
            width: 256, height: 256, options: ["type": "interlace", "period": "48"])
        #expect(out == Data([7]))
        let url = try #require(fake.captured?.url?.absoluteString)
        #expect(url.contains("api/generate"))
        #expect(url.contains("w=256"))
        #expect(url.contains("type=interlace"))
        #expect(url.contains("period=48"))
        #expect(fake.captured?.httpMethod == "GET")
    }

    @Test func nonSuccessStatusThrows() async {
        let fake = FakeHTTP(result: response(Data(), 500))
        let client = PatternForgeClient(baseURL: URL(string: "http://localhost:8080")!, http: fake)
        await #expect(throws: PatternForgeClient.ClientError.self) {
            try await client.makeTile(
                imagePNG: Data([1]), x: 0, y: 0, width: 8, height: 8, options: .init())
        }
    }
}
