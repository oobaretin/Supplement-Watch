import Foundation

/// Persists the user's supplement shelf (watchlist).
public actor ShelfStore {
    public private(set) var items: [SupplementItem] = []
    private let storageKey: String
    private let userDefaults: UserDefaults

    public init(
        storageKey: String = "com.supplementwatch.app.shelf",
        userDefaults: UserDefaults = .standard
    ) {
        self.storageKey = storageKey
        self.userDefaults = userDefaults
        if let data = userDefaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([SupplementItem].self, from: data) {
            self.items = decoded
        }
    }

    public func add(
        _ item: SupplementItem,
        isPro: Bool,
        maxFreeItems: Int = ShelfLimits.freeTierMaxItems
    ) throws {
        guard isPro || items.count < maxFreeItems else {
            throw ShelfError.freeTierCapReached(limit: maxFreeItems)
        }
        guard !items.contains(where: { $0.id == item.id }) else { return }
        items.append(item)
        try persist()
    }

    public func remove(id: UUID) throws {
        items.removeAll { $0.id == id }
        try persist()
    }

    public func update(_ item: SupplementItem) throws {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index] = item
        try persist()
    }

    public func replaceAll(_ newItems: [SupplementItem]) throws {
        items = newItems
        try persist()
    }

    private func persist() throws {
        let data = try JSONEncoder().encode(items)
        userDefaults.set(data, forKey: storageKey)
    }
}

/// Runs FDA checks against the current shelf (cron-friendly).
public struct ShelfCheckService: Sendable {
    public var client: OpenFDAClient
    public var matcher: SupplementMatcher

    public init(client: OpenFDAClient = OpenFDAClient(), matcher: SupplementMatcher = SupplementMatcher()) {
        self.client = client
        self.matcher = matcher
    }

    public func checkShelf(
        supplements: [SupplementItem],
        daysBack: Int = 90,
        limitPerEndpoint: Int = 100
    ) async throws -> [MatchResult] {
        let records = try await client.fetchRecentEnforcement(
            limitPerEndpoint: limitPerEndpoint,
            daysBack: daysBack
        )
        return matcher.matchAll(supplements: supplements, records: records)
    }
}