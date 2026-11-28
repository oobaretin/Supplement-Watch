import XCTest
@testable import SupplementWatchCore

final class SupplementMatcherTests: XCTestCase {
    let matcher = SupplementMatcher()

    func testHighConfidenceBrandAndProductInDescription() {
        let supplement = SupplementItem(brand: "NatureMade", productName: "Vitamin D3 2000 IU")
        let record = FDAEnforcementRecord(
            id: "1",
            recallNumber: "F-123",
            productDescription: "NatureMade Vitamin D3 2000 IU Dietary Supplement Softgels",
            recallingFirm: "Pharmavite LLC",
            reasonForRecall: "Labeling: Incorrect potency",
            sourceEndpoint: .foodEnforcement
        )

        let results = matcher.match(supplement: supplement, records: [record])
        XCTAssertEqual(results.count, 1)
        XCTAssertGreaterThanOrEqual(results[0].confidence, .high)
        XCTAssertGreaterThan(results[0].score, 0.5)
        XCTAssertTrue(results[0].reason.contains("NatureMade") || results[0].reason.contains("Vitamin"))
    }

    func testNoMatchUnrelatedRecord() {
        let supplement = SupplementItem(brand: "Acme", productName: "Zinc Picolinate")
        let record = FDAEnforcementRecord(
            id: "2",
            productDescription: "Frozen chicken nuggets 12oz",
            recallingFirm: "Poultry Co",
            reasonForRecall: "Salmonella",
            sourceEndpoint: .foodEnforcement
        )

        let results = matcher.match(supplement: supplement, records: [record])
        XCTAssertTrue(results.isEmpty)
    }

    func testMediumConfidencePartialBrand() {
        let supplement = SupplementItem(brand: "Garden of Life", productName: "Probiotic")
        let record = FDAEnforcementRecord(
            id: "3",
            productDescription: "Organic meal replacement powder",
            recallingFirm: "Garden of Life LLC",
            reasonForRecall: "Undeclared milk allergen",
            sourceEndpoint: .foodEnforcement
        )

        let results = matcher.match(supplement: supplement, records: [record])
        XCTAssertEqual(results.count, 1)
        XCTAssertGreaterThanOrEqual(results[0].confidence, .medium)
        XCTAssertTrue(results[0].reason.localizedCaseInsensitiveContains("brand"))
    }

    func testMatchAllSortsByScore() {
        let a = SupplementItem(brand: "BrandA", productName: "Magnesium")
        let b = SupplementItem(brand: "BrandB", productName: "Fish Oil")
        let strong = FDAEnforcementRecord(
            id: "s",
            productDescription: "BrandA Magnesium Glycinate capsules",
            sourceEndpoint: .drugEnforcement
        )
        let weak = FDAEnforcementRecord(
            id: "w",
            productDescription: "BrandB assorted vitamins",
            sourceEndpoint: .drugEnforcement
        )

        let results = matcher.matchAll(supplements: [a, b], records: [strong, weak])
        XCTAssertGreaterThanOrEqual(results.count, 1)
        if results.count >= 2 {
            XCTAssertGreaterThanOrEqual(results[0].score, results[1].score)
        }
    }

    func testWeakTokenOverlapDoesNotMatch() {
        let supplement = SupplementItem(brand: "Acme", productName: "Zinc Picolinate")
        let record = FDAEnforcementRecord(
            id: "4",
            productDescription: "Assorted picnic snacks and crackers",
            recallingFirm: "Snack Foods Inc",
            sourceEndpoint: .foodEnforcement
        )
        let results = SupplementMatcher().match(supplement: supplement, records: [record])
        XCTAssertTrue(results.isEmpty)
    }

    func testDisclaimerConstant() {
        XCTAssertTrue(MatchResult.confirmWithFDADisclaimer.contains("FDA"))
        XCTAssertTrue(MatchResult.confirmWithFDADisclaimer.contains("manufacturer"))
    }
}