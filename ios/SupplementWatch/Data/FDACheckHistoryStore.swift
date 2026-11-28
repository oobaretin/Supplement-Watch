import Foundation
import SwiftData

@MainActor
enum FDACheckHistoryStore {
    @discardableResult
    static func record(
        context: ModelContext,
        errorMessage: String?,
        matchCount: Int,
        supplementCount: Int
    ) -> UUID? {
        let run = FDACheckRun(
            errorMessage: errorMessage,
            matchCount: matchCount,
            supplementCount: supplementCount
        )
        context.insert(run)
        try? context.save()
        return run.id
    }

    static func latest(context: ModelContext) -> FDACheckRun? {
        var descriptor = FetchDescriptor<FDACheckRun>(
            sortBy: [SortDescriptor(\.checkedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }
}