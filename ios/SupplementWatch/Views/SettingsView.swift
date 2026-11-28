import SwiftUI
import SupplementWatchCore

struct SettingsView: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var subscriptions: SubscriptionService
    @State private var showPaywall = false
    @State private var proSyncMessage: String?
    @State private var showLegal = false
    @State private var showDeleteAllConfirm = false
    @State private var deleteAllError: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Plan")
                        Spacer()
                        Text(subscriptions.isPro ? "Pro" : "Free")
                            .foregroundStyle(.secondary)
                    }
                    if !subscriptions.isPro {
                        Button("Upgrade to Pro") { showPaywall = true }
                    }
                }

                Section("Monitoring") {
                    if let last = appModel.lastCheckedAt {
                        LabeledContent("Last FDA check", value: last.formatted(date: .abbreviated, time: .shortened))
                    } else {
                        Text("No check yet — add a supplement on Home.")
                            .foregroundStyle(.secondary)
                    }
                    if subscriptions.isPro {
                        if appModel.pushService.authorizationStatus == .authorized {
                            Label("Notifications on", systemImage: "bell.badge.fill")
                                .foregroundStyle(.secondary)
                        } else {
                            Button("Turn on notifications") {
                                Task {
                                    await appModel.pushService.requestAuthorizationAndRegister()
                                    proSyncMessage = await appModel.syncProFeatures()
                                }
                            }
                        }
                        if let proSyncMessage {
                            Text(proSyncMessage)
                                .font(Theme.caption)
                                .foregroundStyle(proSyncMessage.localizedCaseInsensitiveContains("fail") ? .red : .secondary)
                        }
                        if let pushError = appModel.pushService.lastError {
                            Text(pushError).font(Theme.caption).foregroundStyle(.red)
                        }
                    } else {
                        Text("Pro adds automatic checks and push when something may need review.")
                            .font(Theme.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                #if DEBUG
                Section("Developer") {
                    TextField(
                        "Worker base URL",
                        text: Binding(
                            get: { appModel.proSyncService.workerBaseURLString },
                            set: { appModel.proSyncService.workerBaseURLString = $0 }
                        )
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    Button("Sync shelf to Worker") {
                        Task {
                            let err = await appModel.syncProFeatures()
                            proSyncMessage = err ?? "Synced."
                        }
                    }
                    if let token = appModel.pushService.deviceTokenHex {
                        Text("Push token: \(token.prefix(16))…")
                            .font(Theme.captionSecondary.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
                #endif

                Section("Your data") {
                    Button("Delete all supplements and cached FDA results", role: .destructive) {
                        showDeleteAllConfirm = true
                    }
                    if let deleteAllError {
                        Text(deleteAllError).font(Theme.caption).foregroundStyle(.red)
                    }
                }

                Section("Legal & region") {
                    Button("FDA data & disclaimers") { showLegal = true }
                    Link("Privacy Policy", destination: AppLegalConfig.privacyPolicyURL)
                    Link("FDA recalls & alerts", destination: URL(string: "https://www.fda.gov/safety/recalls-market-withdrawals-safety-alerts")!)
                    Link("openFDA", destination: URL(string: "https://open.fda.gov/")!)
                    LabeledContent("Region", value: "United States (EN)")
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .task {
                await appModel.pushService.refreshAuthorizationStatus()
            }
            .confirmationDialog(
                "Delete all data?",
                isPresented: $showDeleteAllConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete everything", role: .destructive) {
                    do {
                        try appModel.deleteAllLocalData()
                        deleteAllError = nil
                    } catch {
                        deleteAllError = error.localizedDescription
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Removes your shelf, match cache, and check history from this device. This cannot be undone.")
            }
            .sheet(isPresented: $showLegal) {
                NavigationStack {
                    ScrollView {
                        DisclaimerBanner()
                            .padding(Theme.screenPadding)
                    }
                    .navigationTitle("Disclaimers")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showLegal = false }
                        }
                    }
                }
            }
        }
    }
}