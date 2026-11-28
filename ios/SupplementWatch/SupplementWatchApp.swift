import SwiftData
import SwiftUI

@main
struct SupplementWatchApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    private let modelContainer: ModelContainer
    @StateObject private var subscriptions: SubscriptionService
    @StateObject private var pushService: PushNotificationService
    @StateObject private var appModel: AppModel

    init() {
        let container: ModelContainer
        do {
            container = try ModelContainer(for: SupplementRecord.self, FDACheckRun.self, CachedMatch.self)
        } catch {
            fatalError("SwiftData ModelContainer failed: \(error)")
        }
        modelContainer = container

        let subs = SubscriptionService()
        let push = PushNotificationService()
        let proSync = ProSyncService()
        let context = ModelContext(container)
        let repository = SwiftDataShelfRepository(context: context)

        _subscriptions = StateObject(wrappedValue: subs)
        _pushService = StateObject(wrappedValue: push)
        _appModel = StateObject(wrappedValue: AppModel(
            subscriptionService: subs,
            pushService: push,
            proSyncService: proSync,
            shelfRepository: repository,
            modelContext: context
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appModel)
                .environmentObject(subscriptions)
                .environmentObject(pushService)
                .modelContainer(modelContainer)
                .readReduceMotion()
                .onAppear {
                    appDelegate.pushService = pushService
                    appModel.proSyncService.registerBackgroundTasks()
                }
                .task {
                    await ShelfMigration.migrateFromLegacyIfNeeded(
                        context: ModelContext(modelContainer)
                    )
                    await appModel.restoreCachedMatchesIfNeeded()
                    let items = await appModel.shelfItems()
                    if !items.isEmpty, appModel.lastCheckedAt == nil {
                        await appModel.refreshFDACheck()
                    }
                    _ = await appModel.syncProFeatures()
                }
        }
    }
}