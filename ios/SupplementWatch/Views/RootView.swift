import SwiftUI

struct RootView: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var subscriptions: SubscriptionService

    var body: some View {
        Group {
            if appModel.onboardingComplete {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .onChange(of: subscriptions.isPro) { _, _ in
            Task { _ = await appModel.syncProFeatures() }
        }
    }
}