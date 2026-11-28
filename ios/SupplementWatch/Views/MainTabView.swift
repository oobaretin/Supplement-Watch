import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        TabView {
            HomeShelfView()
                .tabItem { Label("Home", systemImage: "heart.text.square") }
                .badge(appModel.matches.count)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}