import BackgroundTasks
import Foundation
import SupplementWatchCore
import UIKit

@MainActor
final class ProSyncService {
    static let backgroundTaskID = "com.supplementwatch.app.fda-refresh"
    private let workerDefaultsKey = "com.supplementwatch.app.workerBaseURL"
    private let autoCheckHours: Double = 24

    private let workerClient = WorkerRegistrationClient()
    private weak var appModel: AppModel?

    func bind(appModel: AppModel) { self.appModel = appModel }

    var workerBaseURLString: String {
        get { UserDefaults.standard.string(forKey: workerDefaultsKey) ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: workerDefaultsKey) }
    }

    func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.backgroundTaskID, using: nil) { [weak self] task in
            guard let self, let refresh = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Task { @MainActor in await self.runBackgroundRefresh(refresh) }
        }
    }

    func scheduleBackgroundRefreshIfNeeded(isPro: Bool) {
        guard isPro else { return }
        let request = BGAppRefreshTaskRequest(identifier: Self.backgroundTaskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60 * 12)
        try? BGTaskScheduler.shared.submit(request)
    }

    func runProCycleIfNeeded(isPro: Bool, pushService: PushNotificationService) async -> String? {
        guard isPro, let appModel else { return nil }

        await pushService.refreshAuthorizationStatus()
        if pushService.authorizationStatus == .notDetermined {
            await pushService.requestAuthorizationAndRegister()
        } else if pushService.authorizationStatus == .authorized, pushService.deviceTokenHex == nil {
            UIApplication.shared.registerForRemoteNotifications()
        }

        if shouldRunAutomaticCheck(lastChecked: appModel.lastCheckedAt) {
            await appModel.refreshFDACheck()
        }
        scheduleBackgroundRefreshIfNeeded(isPro: true)

        do {
            try await syncWorkerRegistration(pushService: pushService, appModel: appModel)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func syncWorkerRegistration(pushService: PushNotificationService, appModel: AppModel) async throws {
        guard let base = workerBaseURL else { throw WorkerRegistrationError.invalidBaseURL }
        guard let token = pushService.deviceTokenHex else {
            throw WorkerRegistrationError.httpFailed("Missing push token. Enable notifications on a physical device.")
        }
        try await workerClient.register(baseURL: base, deviceToken: token, supplements: await appModel.shelfItems())
    }

    private var workerBaseURL: URL? {
        let trimmed = resolvedWorkerBaseURLString
        guard let url = URL(string: trimmed), let host = url.host, !host.isEmpty else { return nil }
        guard host != "localhost", host != "127.0.0.1" else { return nil }
        return url
    }

    private var resolvedWorkerBaseURLString: String {
        let override = workerBaseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        if !override.isEmpty { return override }
        return WorkerConfig.baseURLString
    }

    private func shouldRunAutomaticCheck(lastChecked: Date?) -> Bool {
        guard let lastChecked else { return true }
        return Date().timeIntervalSince(lastChecked) > autoCheckHours * 3600
    }

    private func runBackgroundRefresh(_ task: BGAppRefreshTask) async {
        task.expirationHandler = { task.setTaskCompleted(success: false) }
        guard let appModel, appModel.subscriptionService.isPro else {
            task.setTaskCompleted(success: false)
            return
        }
        await appModel.refreshFDACheck()
        _ = try? await syncWorkerRegistration(pushService: appModel.pushService, appModel: appModel)
        scheduleBackgroundRefreshIfNeeded(isPro: true)
        task.setTaskCompleted(success: true)
    }
}