import Foundation
import SwiftData
import SupplementWatchCore

@Model
final class SupplementRecord {
    @Attribute(.unique) var id: UUID
    var brand: String
    var productName: String
    var barcode: String?
    var addedAt: Date
    var notes: String?

    init(
        id: UUID = UUID(),
        brand: String,
        productName: String,
        barcode: String? = nil,
        addedAt: Date = Date(),
        notes: String? = nil
    ) {
        self.id = id
        self.brand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        self.productName = productName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.barcode = barcode
        self.addedAt = addedAt
        self.notes = notes
    }

    func asCoreItem() -> SupplementItem {
        SupplementItem(
            id: id,
            brand: brand,
            productName: productName,
            barcode: barcode,
            addedAt: addedAt,
            notes: notes
        )
    }

    static func from(_ item: SupplementItem) -> SupplementRecord {
        SupplementRecord(
            id: item.id,
            brand: item.brand,
            productName: item.productName,
            barcode: item.barcode,
            addedAt: item.addedAt,
            notes: item.notes
        )
    }
}