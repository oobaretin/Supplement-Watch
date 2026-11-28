import Foundation
import SwiftData

@Model
final class FDACheckRun {
    @Attribute(.unique) var id: UUID
    var checkedAt: Date
    var errorMessage: String?
    var matchCount: Int
    var supplementCount: Int

    init(
        id: UUID = UUID(),
        checkedAt: Date = Date(),
        errorMessage: String? = nil,
        matchCount: Int = 0,
        supplementCount: Int = 0
    ) {
        self.id = id
        self.checkedAt = checkedAt
        self.errorMessage = errorMessage
        self.matchCount = matchCount
        self.supplementCount = supplementCount
    }
}