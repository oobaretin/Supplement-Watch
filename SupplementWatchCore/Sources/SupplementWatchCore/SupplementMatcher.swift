import Foundation

/// Matches shelf supplements against openFDA enforcement records.
public struct SupplementMatcher: Sendable {
    public var highConfidenceThreshold: Double
    public var mediumConfidenceThreshold: Double

    public init(
        highConfidenceThreshold: Double = 0.62,
        mediumConfidenceThreshold: Double = 0.38
    ) {
        self.highConfidenceThreshold = highConfidenceThreshold
        self.mediumConfidenceThreshold = mediumConfidenceThreshold
    }

    public func match(
        supplement: SupplementItem,
        records: [FDAEnforcementRecord]
    ) -> [MatchResult] {
        records.compactMap { record in
            score(supplement: supplement, record: record).map { score, confidence, reason in
                MatchResult(
                    supplement: supplement,
                    record: record,
                    confidence: confidence,
                    score: score,
                    reason: reason
                )
            }
        }
        .sorted { $0.score > $1.score }
    }

    public func matchAll(
        supplements: [SupplementItem],
        records: [FDAEnforcementRecord]
    ) -> [MatchResult] {
        supplements.flatMap { match(supplement: $0, records: records) }
            .sorted { lhs, rhs in
                if lhs.score != rhs.score { return lhs.score > rhs.score }
                return lhs.supplement.displayTitle < rhs.supplement.displayTitle
            }
    }

  private func score(
        supplement: SupplementItem,
        record: FDAEnforcementRecord
    ) -> (Double, MatchConfidence, String)? {
        let searchable = record.searchableText
        guard !searchable.isEmpty else { return nil }

        let brand = supplement.brand
        let product = supplement.productName
        let itemTokens = StringMatching.tokens(from: "\(brand) \(product)")
        let recordTokens = StringMatching.tokens(from: searchable)
        let overlap = StringMatching.jaccard(itemTokens, recordTokens)

        var score = overlap
        var reasons: [String] = []

        if !brand.isEmpty, StringMatching.containsWholeToken(brand, in: searchable) {
            score += 0.35
            if let firm = record.recallingFirm, firm.localizedCaseInsensitiveContains(brand) {
                reasons.append("Brand \"\(brand)\" appears in the recalling firm name.")
            } else {
                reasons.append("Brand \"\(brand)\" appears in the FDA record text.")
            }
        }

        if !product.isEmpty, StringMatching.containsWholeToken(product, in: searchable) {
            score += 0.25
            reasons.append("Product name \"\(product)\" appears in the enforcement description.")
        } else if !product.isEmpty {
            let productTokens = StringMatching.tokens(from: product)
            let productOverlap = StringMatching.jaccard(productTokens, recordTokens)
            if productOverlap >= 0.25 {
                score += 0.15
                reasons.append("Several product name terms overlap with the FDA description.")
            }
        }

        if overlap >= 0.2 {
            reasons.append(String(format: "Keyword overlap score: %.0f%%.", overlap * 100))
        }

        if let reasonRecall = record.reasonForRecall, !reasonRecall.isEmpty {
            reasons.append("FDA-listed reason: \(reasonRecall.prefix(120))\(reasonRecall.count > 120 ? "…" : "")")
        }

        score = min(score, 1.0)

        let brandMatched = !brand.isEmpty && StringMatching.containsWholeToken(brand, in: searchable)
        let productTokens = StringMatching.tokens(from: product)
        let productOverlap = StringMatching.jaccard(productTokens, recordTokens)
        let productMatched = !product.isEmpty && (
            StringMatching.containsWholeToken(product, in: searchable) || productOverlap >= 0.35
        )
        let strongOverlap = overlap >= 0.35

        guard brandMatched || productMatched || strongOverlap else { return nil }
        guard score >= mediumConfidenceThreshold else { return nil }

        let confidence: MatchConfidence
        if score >= highConfidenceThreshold {
            confidence = .high
        } else if score >= mediumConfidenceThreshold {
            confidence = .medium
        } else {
            confidence = .low
        }

        if reasons.isEmpty {
            reasons.append("Partial text similarity to your saved supplement.")
        }

        let reason = reasons.joined(separator: " ")
        return (score, confidence, reason)
    }
}