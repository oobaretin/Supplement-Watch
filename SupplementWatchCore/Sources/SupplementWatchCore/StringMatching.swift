import Foundation

enum StringMatching {
    /// Splits user-facing text into normalized tokens for overlap scoring.
    static func tokens(from text: String) -> Set<String> {
        let lowered = text.lowercased()
        let cleaned = lowered.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) {
                return Character(scalar)
            }
            return " "
        }
        let folded = String(cleaned)
        return Set(
            folded
                .split(whereSeparator: { $0.isWhitespace })
                .map(String.init)
                .filter { $0.count >= 2 }
        )
    }

    static func jaccard(_ a: Set<String>, _ b: Set<String>) -> Double {
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        let intersection = a.intersection(b).count
        let union = a.union(b).count
        return Double(intersection) / Double(union)
    }

    static func containsWholeToken(_ needle: String, in haystack: String) -> Bool {
        let n = needle.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard n.count >= 2 else { return false }
        let pattern = "\\b\(NSRegularExpression.escapedPattern(for: n))\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return haystack.lowercased().contains(n)
        }
        let range = NSRange(haystack.startIndex..<haystack.endIndex, in: haystack)
        return regex.firstMatch(in: haystack, options: [], range: range) != nil
    }
}