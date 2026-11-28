import Foundation
import SwiftData

@Model
final class CachedMatch {
    @Attribute(.unique) var id: UUID
    var supplementId: UUID
    var recordStableId: String
    var confidence: String
    var score: Double
    var reason: String
    var recordJSON: Data
    var cachedAt: Date
    var checkRunId: UUID?
    var seenAt: Date?

    init(
        id: UUID = UUID(),
        supplementId: UUID,
        recordStableId: String,
        confidence: String,
        score: Double,
        reason: String,
        recordJSON: Data,
        cachedAt: Date = Date(),
        checkRunId: UUID? = nil,
        seenAt: Date? = nil
    ) {
        self.id = id
        self.supplementId = supplementId
        self.recordStableId = recordStableId
        self.confidence = confidence
        self.score = score
        self.reason = reason
        self.recordJSON = recordJSON
        self.cachedAt = cachedAt
        self.checkRunId = checkRunId
        self.seenAt = seenAt
    }
}