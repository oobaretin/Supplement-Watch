import Foundation
import UserNotifications
import UIKit

@MainActor
final class PushNotificationService: ObservableObject {
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var deviceTokenHex: String?
    @Published var lastError: String?

    private let tokenDefaultsKey = "com.supplementwatch.app.pushToken"

    init() {
        deviceTokenHex = UserDefaults.standard.string(forKey: tokenDefaultsKey)
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestAuthorizationAndRegister() async {
        lastError = nil
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
            await refreshAuthorizationStatus()
            guard granted else {
                lastError = "Notification permission was not granted."
                return
            }
            UIApplication.shared.registerForRemoteNotifications()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func handleDeviceToken(_ data: Data) {
        let hex = data.map { String(format: "%02.2hhx", $0) }.joined()
        deviceTokenHex = hex
        UserDefaults.standard.set(hex, forKey: tokenDefaultsKey)
    }

    func handleRegistrationFailure(_ error: Error) {
        lastError = error.localizedDescription
    }

    func clearStoredTokenForPrivacyReset() {
        deviceTokenHex = nil
        UserDefaults.standard.removeObject(forKey: tokenDefaultsKey)
    }
}