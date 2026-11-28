import XCTest
@testable import SupplementWatchCore

final class ShelfStoreTests: XCTestCase {
    func testFreeTierCap() async throws {
        let defaults = UserDefaults(suiteName: "SupplementWatchTests.\(UUID().uuidString)")!
        let store = ShelfStore(storageKey: "shelf", userDefaults: defaults)

        for i in 0..<ShelfLimits.freeTierMaxItems {
            try await store.add(
                SupplementItem(brand: "B\(i)", productName: "P\(i)"),
                isPro: false
            )
        }

        await XCTAssertThrowsErrorAsync(try await store.add(
            SupplementItem(brand: "Extra", productName: "Item"),
            isPro: false
        )) { error in
            XCTAssertEqual(error as? ShelfError, .freeTierCapReached(limit: ShelfLimits.freeTierMaxItems))
        }
    }

    func testProBypassesCap() async throws {
        let defaults = UserDefaults(suiteName: "SupplementWatchTests.\(UUID().uuidString)")!
        let store = ShelfStore(storageKey: "shelf", userDefaults: defaults)

        for i in 0..<ShelfLimits.freeTierMaxItems + 3 {
            try await store.add(
                SupplementItem(brand: "B\(i)", productName: "P\(i)"),
                isPro: true
            )
        }

        let items = await store.items
        XCTAssertEqual(items.count, ShelfLimits.freeTierMaxItems + 3)
    }
}

private func XCTAssertThrowsErrorAsync<T>(
    _ expression: @autoclosure () async throws -> T,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line,
    _ errorHandler: (_ error: Error) -> Void = { _ in }
) async {
    do {
        _ = try await expression()
        XCTFail(message(), file: file, line: line)
    } catch {
        errorHandler(error)
    }
}