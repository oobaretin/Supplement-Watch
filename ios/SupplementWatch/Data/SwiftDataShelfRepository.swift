import Foundation
import SwiftData
import SupplementWatchCore

/// SwiftData-backed shelf (replaces `ShelfStore` persistence).
@MainActor
final class SwiftDataShelfRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func items() throws -> [SupplementItem] {
        let descriptor = FetchDescriptor<SupplementRecord>(
            sortBy: [SortDescriptor(\.addedAt, order: .forward)]
        )
        return try context.fetch(descriptor).map { $0.asCoreItem() }
    }

    func add(_ item: SupplementItem, isPro: Bool) throws {
        let maxFree = ShelfLimits.freeTierMaxItems
        let count = try items().count
        guard isPro || count < maxFree else {
            throw ShelfError.freeTierCapReached(limit: maxFree)
        }
        let record = SupplementRecord.from(item)
        context.insert(record)
        try context.save()
    }

    func remove(id: UUID) throws {
        let descriptor = FetchDescriptor<SupplementRecord>(
            predicate: #Predicate { $0.id == id }
        )
        guard let record = try context.fetch(descriptor).first else { return }
        context.delete(record)
        try context.save()
    }

    func deleteAll() throws {
        let records = try context.fetch(FetchDescriptor<SupplementRecord>())
        for record in records {
            context.delete(record)
        }
        try context.save()
    }
}

enum ShelfMigration {
    /// One-time import from legacy `UserDefaults` shelf.
    @MainActor
    static func migrateFromLegacyIfNeeded(context: ModelContext) async {
        let existing = (try? context.fetchCount(FetchDescriptor<SupplementRecord>())) ?? 0
        guard existing == 0 else { return }

        let legacy = ShelfStore()
        let legacyItems = await legacy.items
        guard !legacyItems.isEmpty else { return }

        for item in legacyItems {
            context.insert(SupplementRecord.from(item))
        }
        try? context.save()
    }
}