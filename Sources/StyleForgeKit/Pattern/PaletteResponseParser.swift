import Foundation

/// The pure, tested heart of OS-1: where code decides. Takes the model's raw JSON answer and turns
/// it into a list of `GeneratedPalette` that is guaranteed well-formed — every hex has parsed
/// through `RGBColor(hex:)`, duplicates and bad entries are dropped, and the count is capped.
///
/// It never throws and never crashes: malformed JSON (or anything that isn't the expected shape)
/// returns an empty array. Nothing the model says reaches a render without passing through here.
public enum PaletteResponseParser {
    /// Hard ceiling on palettes kept from one response, however many the model returns.
    public static let maxCount = 8

    /// One entry as the model is asked to emit it. `name` is optional so a missing label still
    /// yields a usable palette (we synthesize one) rather than discarding good colors.
    private struct Raw: Decodable {
        let name: String?
        let fg: String
        let bg: String
    }

    /// Parse, validate, de-duplicate and cap. `limit` is clamped to `1...maxCount`.
    ///
    /// Accepts either a bare array `[{name,fg,bg}]` or a single-key object wrapping that array
    /// (e.g. `{"palettes":[...]}`), since small models sometimes wrap the result. Anything else
    /// yields `[]`.
    public static func parse(_ json: String, limit: Int = maxCount) -> [GeneratedPalette] {
        let cap = min(max(limit, 1), maxCount)
        guard let data = json.data(using: .utf8) else { return [] }
        let raws = decodeRaws(from: data)

        var result: [GeneratedPalette] = []
        var seen = Set<String>()
        for raw in raws {
            // Code decides: a hex that doesn't parse is rejected, not guessed at.
            guard let fg = RGBColor(hex: raw.fg), let bg = RGBColor(hex: raw.bg) else { continue }
            let fgHex = canonical(fg)
            let bgHex = canonical(bg)
            let key = "\(fgHex)-\(bgHex)"
            if seen.contains(key) { continue }  // same two tones already kept
            seen.insert(key)

            let name = cleanedName(raw.name, index: result.count)
            result.append(GeneratedPalette(name: name, fgHex: fgHex, bgHex: bgHex))
            if result.count >= cap { break }
        }
        return result
    }

    /// Try a bare array first; fall back to the first array value of a wrapping object.
    private static func decodeRaws(from data: Data) -> [Raw] {
        let decoder = JSONDecoder()
        if let raws = try? decoder.decode([Raw].self, from: data) {
            return raws
        }
        if let wrapped = try? decoder.decode([String: [Raw]].self, from: data) {
            // Deterministic pick: the entries under the alphabetically-first key.
            return wrapped.sorted { $0.key < $1.key }.first?.value ?? []
        }
        return []
    }

    /// Canonical "RRGGBB" (uppercase, no `#`) via the one hex formatter, so dedup keys match.
    private static func canonical(_ color: RGBColor) -> String {
        String(color.hex.dropFirst())  // `hex` is "#RRGGBB"
    }

    private static func cleanedName(_ raw: String?, index: Int) -> String {
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Palette \(index + 1)" : trimmed
    }
}
