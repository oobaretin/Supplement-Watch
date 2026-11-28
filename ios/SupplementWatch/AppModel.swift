import Foundation
import SwiftData
import SupplementWatchCore

@MainActor
final class AppModel: ObservableObject {
    @Published var onboardingComplete: Bool
    @Published private(set) var matches: [MatchResult] = []
    @Published private(set) var isCheckingFDA = false
    @Published var lastCheckError: String?
    @Published var lastCheckedAt: Date?

    let shelfRepository: SwiftDataShelfRepository
    let subscriptionService: SubscriptionService
    let checkService: ShelfCheckService
    let openFoodFacts: OpenFoodFactsClient
    let pushService: PushNotificationService
    let proSyncService: ProSyncService
    private let modelContext: ModelContext

    private let onboardingKey = "com.supplementwatch.app.onboarding"

    init(
        subscriptionService: SubscriptionService,
        pushService: PushNotificationService,
        proSyncService: ProSyncService,
        shelfRepository: SwiftDataShelfRepository,
        modelContext: ModelContext,
        checkService: ShelfCheckService = ShelfCheckService(),
        openFoodFacts: OpenFoodFactsClient = OpenFoodFactsClient()
    ) {
        self.shelfRepository = shelfRepository
        self.modelContext = modelContext
        self.subscriptionService = subscriptionService
        self.checkService = checkService
        self.openFoodFacts = openFoodFacts
        self.pushService = pushService
        self.proSyncService = proSyncService
        self.onboardingComplete = UserDefaults.standard.bool(forKey: onboardingKey)
        self.proSyncService.bind(appModel: self)
    }

    func syncProFeatures() async -> String? {
        await proSyncService.runProCycleIfNeeded(isPro: subscriptionService.isPro, pushService: pushService)
    }

    func completeOnboarding() {
        onboardingComplete = true
        UserDefaults.standard.set(true, forKey: onboardingKey)
    }

    func shelfItems() async -> [SupplementItem] {
        (try? shelfRepository.items()) ?? []
    }

    func addSupplement(brand: String, productName: String, barcode: String?, runFDACheck: Bool = true) async throws {
        let item = SupplementItem(brand: brand, productName: productName, barcode: barcode)
        let isPro = subscriptionService.isPro
        try shelfRepository.add(item, isPro: isPro)
        if runFDACheck {
            await refreshFDACheck()
        }
        _ = await syncProFeatures()
    }

    func removeSupplement(id: UUID) async throws {
        try shelfRepository.remove(id: id)
        matches.removeAll { $0.supplement.id == id }
        try? persistMatches(checkRunId: nil)
        _ = await syncProFeatures()
    }

    func restoreCachedMatchesIfNeeded() async {
        let items = (try? shelfRepository.items()) ?? []
        guard matches.isEmpty else { return }
        if let cached = try? MatchCacheStore.loadValid(context: modelContext, supplements: items), !cached.isEmpty {
            matches = cached
            lastCheckedAt = MatchCacheStore.latestCacheDate(context: modelContext)
        }
    }

    func markMatchSeen(_ matchId: UUID) {
        MatchCacheStore.markSeen(context: modelContext, matchId: matchId)
    }

    func refreshFDACheck() async {
        guard !isCheckingFDA else { return }
        isCheckingFDA = true
        lastCheckError = nil
        defer { isCheckingFDA = false }

        let items = (try? shelfRepository.items()) ?? []
        guard !items.isEmpty else {
            matches = []
            lastCheckedAt = Date()
            try? MatchCacheStore.replaceAll(context: modelContext, matches: [], checkRunId: nil)
            return
        }

        do {
            matches = try await checkService.checkShelf(supplements: items)
            lastCheckedAt = Date()
            try persistMatches(checkRunId: nil)
        } catch {
            lastCheckError = error.localizedDescription
        }
    }

    private func persistMatches(checkRunId: UUID?) throws {
        try MatchCacheStore.replaceAll(context: modelContext, matches: matches, checkRunId: checkRunId)
    }

    func lookupBarcode(_ code: String) async -> OpenFoodFactsProduct? {
        try? await openFoodFacts.fetchProduct(barcode: code)
    }
}