import Foundation
import Testing

@testable import StyleForgeKit

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

@Suite struct PaletteResponseParserTests {

    @Test func keepsOnlyValidHexEntries() {
        let json = """
            [
              {"name": "Good", "fg": "#2E2A4F", "bg": "#EFE6D3"},
              {"name": "No hash", "fg": "7B1E28", "bg": "EDE2CC"},
              {"name": "Short fg", "fg": "#FFF", "bg": "#000000"},
              {"name": "Junk bg", "fg": "#112233", "bg": "ZZZZZZ"}
            ]
            """
        let palettes = PaletteResponseParser.parse(json)
        #expect(palettes.map(\.name) == ["Good", "No hash"])
        // Canonicalized to "RRGGBB", no '#'.
        #expect(palettes[0].fgHex == "2E2A4F")
        #expect(palettes[1].fgHex == "7B1E28")
    }

    @Test func malformedJSONReturnsEmpty() {
        #expect(PaletteResponseParser.parse("not json at all").isEmpty)
        #expect(PaletteResponseParser.parse("").isEmpty)
        #expect(PaletteResponseParser.parse("{ broken").isEmpty)
    }

    @Test func dropsDuplicateColorPairs() {
        let json = """
            [
              {"name": "First", "fg": "#2E2A4F", "bg": "#EFE6D3"},
              {"name": "Same tones, other label", "fg": "2e2a4f", "bg": "efe6d3"},
              {"name": "Different", "fg": "#1A1A1A", "bg": "#FFFFFF"}
            ]
            """
        let palettes = PaletteResponseParser.parse(json)
        #expect(palettes.map(\.name) == ["First", "Different"])
    }

    @Test func capsTheCount() {
        let entries = (0..<20).map { i -> String in
            // Distinct fg per entry so none are deduped away.
            let raw = String(i + 1, radix: 16)
            let hex = String(repeating: "0", count: 6 - raw.count) + raw
            return ##"{"name":"P\##(i)","fg":"#\##(hex)","bg":"#FFFFFF"}"##
        }
        let json = "[\(entries.joined(separator: ","))]"
        #expect(PaletteResponseParser.parse(json).count == PaletteResponseParser.maxCount)
        #expect(PaletteResponseParser.parse(json, limit: 3).count == 3)
    }

    @Test func synthesizesMissingNames() {
        let json = ##"[{"fg":"#112233","bg":"#FFFFFF"},{"name":"  ","fg":"#223344","bg":"#FFFFFF"}]"##
        let palettes = PaletteResponseParser.parse(json)
        #expect(palettes.map(\.name) == ["Palette 1", "Palette 2"])
    }

    @Test func unwrapsSingleKeyObject() {
        let json = ##"{"palettes":[{"name":"Wrapped","fg":"#2E2A4F","bg":"#EFE6D3"}]}"##
        let palettes = PaletteResponseParser.parse(json)
        #expect(palettes.map(\.name) == ["Wrapped"])
    }
}

/// A no-network source: hand it canned palettes (or an error) and drive the flow a view model would.
private struct FakeThemePaletteSource: ThemePaletteSource {
    enum Outcome {
        case success([GeneratedPalette])
        case failure(any Error)
    }
    let outcome: Outcome
    func palettes(theme: String) async throws -> [GeneratedPalette] {
        switch outcome {
        case .success(let palettes): return palettes
        case .failure(let error): throw error
        }
    }
}

private final class FakeHTTP: HTTPPosting, @unchecked Sendable {
    var captured: URLRequest?
    let result: (Data, URLResponse)
    init(result: (Data, URLResponse)) { self.result = result }
    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        captured = request
        return result
    }
}

@Suite struct ThemePaletteSourceTests {

    @Test func fakeSourceDrivesAModelLevelFlowWithoutNetwork() async throws {
        let canned = [
            GeneratedPalette(name: "Ember", fgHex: "5A1A1A", bgHex: "F2ECE0"),
            GeneratedPalette(name: "Moss", fgHex: "1E3A2E", bgHex: "ECE8D8"),
        ]
        let source: any ThemePaletteSource = FakeThemePaletteSource(outcome: .success(canned))
        let result = try await source.palettes(theme: "autumn woodland")
        #expect(result == canned)
        #expect(result.first?.fg == RGBColor(r: 0x5A, g: 0x1A, b: 0x1A))
    }

    @Test func fakeSourceCanSurfaceAnError() async {
        let source = FakeThemePaletteSource(outcome: .failure(URLError(.cannotConnectToHost)))
        await #expect(throws: URLError.self) {
            _ = try await source.palettes(theme: "anything")
        }
    }

    @Test func ollamaClientParsesChatEnvelopeThroughTheValidator() async throws {
        // The palette array arrives as a JSON *string* inside message.content (Ollama's shape).
        let inner = ##"[{\"name\":\"Ink\",\"fg\":\"#2E2A4F\",\"bg\":\"#EFE6D3\"},"##
            + ##"{\"name\":\"Bad\",\"fg\":\"nope\",\"bg\":\"#FFFFFF\"}]"##
        let envelope = Data(##"{"message":{"role":"assistant","content":"\##(inner)"}}"##.utf8)
        let http = FakeHTTP(
            result: (
                envelope,
                HTTPURLResponse(
                    url: URL(string: "http://localhost:11434/api/chat")!, statusCode: 200,
                    httpVersion: nil, headerFields: nil)!
            ))
        let client = OllamaClient(http: http)

        let palettes = try await client.palettes(theme: "ink study")
        #expect(palettes.map(\.name) == ["Ink"])  // the invalid entry is dropped by the validator
        let request = try #require(http.captured)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.absoluteString == "http://localhost:11434/api/chat")
    }

    @Test func ollamaClientThrowsOnNonSuccessStatus() async {
        let http = FakeHTTP(
            result: (
                Data(),
                HTTPURLResponse(
                    url: URL(string: "http://localhost:11434/api/chat")!, statusCode: 500,
                    httpVersion: nil, headerFields: nil)!
            ))
        let client = OllamaClient(http: http)
        await #expect(throws: OllamaClient.ClientError.self) {
            _ = try await client.palettes(theme: "x")
        }
    }
}
