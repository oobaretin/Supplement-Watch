import Foundation
import SwiftData
import SupplementWatchCore

@MainActor
enum MatchCacheStore {
    static func replaceAll(
        context: ModelContext,
        matches: [MatchResult],
        checkRunId: UUID?
    ) throws {
        let existing = try context.fetch(FetchDescriptor<CachedMatch>())
        for row in existing {
            context.delete(row)
        }

        let encoder = JSONEncoder()
        for match in matches {
            let recordData = try encoder.encode(match.record)
            let cached = CachedMatch(
                id: match.id,
                supplementId: match.supplement.id,
                recordStableId: match.record.id,
                confidence: match.confidence.rawValue,
                score: match.score,
                reason: match.reason,
                recordJSON: recordData,
                cachedAt: match.matchedAt,
                checkRunId: checkRunId
            )
            context.insert(cached)
        }
        try context.save()
    }

    static func loadValid(
        context: ModelContext,
        supplements: [SupplementItem]
    ) throws -> [MatchResult] {
        let shelfIDs = Set(supplements.map(\.id))
        let supplementByID = Dictionary(uniqueKeysWithValues: supplements.map { ($0.id, $0) })
        let rows = try context.fetch(
            FetchDescriptor<CachedMatch>(sortBy: [SortDescriptor(\.score, order: .reverse)])
        )
        let decoder = JSONDecoder()

        return rows.compactMap { row in
            guard shelfIDs.contains(row.supplementId),
                  let supplement = supplementByID[row.supplementId],
                  let record = try? decoder.decode(FDAEnforcementRecord.self, from: row.recordJSON),
                  let confidence = MatchConfidence(rawValue: row.confidence)
            else { return nil }

            return MatchResult(
                id: row.id,
                supplement: supplement,
                record: record,
                confidence: confidence,
                score: row.score,
                reason: row.reason,
                matchedAt: row.cachedAt
            )
        }
    }

    static func latestCacheDate(context: ModelContext) -> Date? {
        var descriptor = FetchDescriptor<CachedMatch>(
            sortBy: [SortDescriptor(\.cachedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first?.cachedAt
    }

    static func markSeen(context: ModelContext, matchId: UUID) {
        let descriptor = FetchDescriptor<CachedMatch>(
            predicate: #Predicate { $0.id == matchId }
        )
        guard let row = try? context.fetch(descriptor).first else { return }
        row.seenAt = Date()
        try? context.save()
    }
}