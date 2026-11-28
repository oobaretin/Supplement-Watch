import Foundation

/// A supplement the user tracks on their shelf.
public struct SupplementItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var brand: String
    public var productName: String
    public var barcode: String?
    public var addedAt: Date
    public var notes: String?

    public init(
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

    public var displayTitle: String {
        if productName.isEmpty { return brand }
        if brand.isEmpty { return productName }
        return "\(brand) — \(productName)"
    }
}

/// Normalized enforcement record from openFDA (food or drug enforcement endpoints).
public struct FDAEnforcementRecord: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let recallNumber: String?
    public let productDescription: String?
    public let recallingFirm: String?
    public let reasonForRecall: String?
    public let classification: String?
    public let status: String?
    public let reportDate: String?
    public let distributionPattern: String?
    public let voluntaryMandated: String?
    public let sourceEndpoint: OpenFDAEndpoint

    public init(
        id: String,
        recallNumber: String? = nil,
        productDescription: String? = nil,
        recallingFirm: String? = nil,
        reasonForRecall: String? = nil,
        classification: String? = nil,
        status: String? = nil,
        reportDate: String? = nil,
        distributionPattern: String? = nil,
        voluntaryMandated: String? = nil,
        sourceEndpoint: OpenFDAEndpoint
    ) {
        self.id = id
        self.recallNumber = recallNumber
        self.productDescription = productDescription
        self.recallingFirm = recallingFirm
        self.reasonForRecall = reasonForRecall
        self.classification = classification
        self.status = status
        self.reportDate = reportDate
        self.distributionPattern = distributionPattern
        self.voluntaryMandated = voluntaryMandated
        self.sourceEndpoint = sourceEndpoint
    }

    /// Text fields used for matching against shelf items.
    public var searchableText: String {
        [productDescription, recallingFirm, reasonForRecall]
            .compactMap { $0 }
            .joined(separator: " ")
    }
}

public enum OpenFDAEndpoint: String, Codable, Sendable {
    case foodEnforcement = "food/enforcement"
    case drugEnforcement = "drug/enforcement"
}

public enum MatchConfidence: String, Codable, Sendable, Comparable {
    case low
    case medium
    case high

    private var rank: Int {
        switch self {
        case .low: return 0
        case .medium: return 1
        case .high: return 2
        }
    }

    public static func < (lhs: MatchConfidence, rhs: MatchConfidence) -> Bool {
        lhs.rank < rhs.rank
    }
}

/// Result of matching a shelf item to an FDA enforcement record.
public struct MatchResult: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let supplement: SupplementItem
    public let record: FDAEnforcementRecord
    public let confidence: MatchConfidence
    public let score: Double
    public let reason: String
    public let matchedAt: Date

    public static let confirmWithFDADisclaimer =
        "This is not medical advice. Confirm details with FDA.gov and the manufacturer before changing what you take."

    public init(
        id: UUID = UUID(),
        supplement: SupplementItem,
        record: FDAEnforcementRecord,
        confidence: MatchConfidence,
        score: Double,
        reason: String,
        matchedAt: Date = Date()
    ) {
        self.id = id
        self.supplement = supplement
        self.record = record
        self.confidence = confidence
        self.score = score
        self.reason = reason
        self.matchedAt = matchedAt
    }
}

public enum ShelfError: Error, Equatable, LocalizedError {
    case freeTierCapReached(limit: Int)
    case invalidInput

    public var errorDescription: String? {
        switch self {
        case .freeTierCapReached(let limit):
            return "Free tier is limited to \(limit) supplements. Upgrade to Pro for unlimited shelf space."
        case .invalidInput:
            return "Enter a brand or product name (200 characters max each)."
        }
    }
}

public struct ShelfLimits {
    public static let freeTierMaxItems = 10
}