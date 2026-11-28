import SwiftData
import SwiftUI
import SupplementWatchCore

struct HomeShelfView: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var subscriptions: SubscriptionService
    @Environment(\.modelContext) private var modelContext

    @Namespace private var detailZoom
    @State private var viewModel: HomeViewModel?

    var body: some View {
        Group {
            if let viewModel {
                @Bindable var vm = viewModel
                NavigationStack(path: $vm.navigationPath) {
                    homeBody(viewModel: vm)
                        .navigationTitle("Supplement Watch")
                        .navigationBarTitleDisplayMode(.large)
                        .navigationDestination(for: HomeRoute.self) { route in
                            destination(for: route, viewModel: vm)
                        }
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            if viewModel == nil {
                viewModel = HomeViewModel(appModel: appModel, modelContext: modelContext)
            }
            await viewModel?.reload()
        }
        .onAppear {
            if viewModel == nil {
                viewModel = HomeViewModel(appModel: appModel, modelContext: modelContext)
            }
        }
        .onChange(of: viewModel?.navigationPath.count) { _, _ in
            Task { await viewModel?.reload() }
        }
        .onChange(of: appModel.dataRevision) { _, _ in
            Task { await viewModel?.reload() }
        }
    }

    @ViewBuilder
    private func homeBody(viewModel: HomeViewModel) -> some View {
        if viewModel.items.isEmpty && !viewModel.isCheckingFDA {
            emptyState(viewModel: viewModel)
        } else {
            mainContent(viewModel: viewModel)
        }
    }

    @ViewBuilder
    private func destination(for route: HomeRoute, viewModel: HomeViewModel) -> some View {
        switch route {
        case .add(let completeOnboarding):
            AddSupplementView(completeOnboardingOnSave: completeOnboarding)
        case .supplement(let id):
            if let item = viewModel.items.first(where: { $0.id == id }) {
                SupplementDetailView(
                    supplement: item,
                    zoomNamespace: detailZoom,
                    zoomID: zoomSupplementID(item.id)
                )
                .detailZoomTransition(sourceID: zoomSupplementID(item.id), namespace: detailZoom)
            } else {
                ContentUnavailableView("Not found", systemImage: "questionmark")
            }
        case .match(let id):
            if let match = viewModel.matches.first(where: { $0.id == id }) {
                MatchDetailView(
                    match: match,
                    zoomNamespace: detailZoom,
                    zoomID: zoomMatchID(match.id)
                )
                .detailZoomTransition(sourceID: zoomMatchID(match.id), namespace: detailZoom)
            } else {
                ContentUnavailableView("Not found", systemImage: "questionmark")
            }
        }
    }

    private func emptyState(viewModel: HomeViewModel) -> some View {
        VStack(spacing: Theme.sectionSpacing) {
            Spacer()
            ContentUnavailableView {
                Label("Your shelf is empty", systemImage: "leaf.circle")
            } description: {
                Text("Add what you take. We'll check recent FDA data for possible mentions.")
            }
            Spacer()
            bottomActions(viewModel: viewModel)
        }
        .padding(Theme.screenPadding)
        .successPulse(trigger: pulseBinding(viewModel))
    }

    private func mainContent(viewModel: HomeViewModel) -> some View {
        ZStack(alignment: .bottom) {
            List {
                statusSection(viewModel: viewModel)
                    .redacted(reason: viewModel.isCheckingFDA ? .placeholder : [])

                if !viewModel.matches.isEmpty {
                    matchesSection(viewModel: viewModel)
                        .maskReveal(isVisible: !viewModel.isCheckingFDA)
                        .opacity(viewModel.checkFocusPhase == .spotlightResults ? 1 : 0.92)
                } else if let last = viewModel.lastCheckedAt, !viewModel.isCheckingFDA {
                    allClearSection(lastChecked: last, itemCount: viewModel.items.count)
                }

                shelfSection(viewModel: viewModel)
                    .opacity(shelfDimmed(viewModel) ? 0.45 : 1)
                    .animation(Motion.springSoft, value: viewModel.checkFocusPhase)

                DisclaimerFooter()
                    .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 100, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listStyle(.insetGrouped)
            .refreshable {
                await viewModel.checkFDA()
                await viewModel.reload()
            }

            bottomActions(viewModel: viewModel)
                .padding(Theme.screenPadding)
                .background(.ultraThinMaterial)
        }
        .successPulse(trigger: pulseBinding(viewModel))
    }

    private func shelfDimmed(_ viewModel: HomeViewModel) -> Bool {
        viewModel.isCheckingFDA || viewModel.checkFocusPhase == .spotlightResults
    }

    private func pulseBinding(_ viewModel: HomeViewModel) -> Binding<Bool> {
        Binding(
            get: { viewModel.pulseShelf },
            set: { viewModel.pulseShelf = $0 }
        )
    }

    private func bottomActions(viewModel: HomeViewModel) -> some View {
        VStack(spacing: Theme.spaceM) {
            Button {
                Task {
                    await viewModel.checkFDA()
                    await viewModel.reload()
                }
            } label: {
                Label("Check FDA now", systemImage: viewModel.checkIconPhase ? "checkmark.circle" : "arrow.clockwise")
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(viewModel.items.isEmpty || viewModel.isCheckingFDA)
            .accessibilityLabel("Check FDA data")

            Button("Add supplement") {
                viewModel.openAdd()
            }
            .buttonStyle(SecondaryActionButtonStyle())
            .accessibilityHint("Opens add supplement form")
        }
    }

    private func statusSection(viewModel: HomeViewModel) -> some View {
        Section {
            if viewModel.isCheckingFDA {
                HStack(spacing: Theme.spaceM) {
                    ProgressView()
                    Text("Checking recent FDA data…")
                        .font(Theme.bodySecondary)
                }
            } else if let error = viewModel.lastCheckError {
                VStack(alignment: .leading, spacing: Theme.spaceS) {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(Theme.caption)
                        .foregroundStyle(.red)
                    if viewModel.lastCheckedAt != nil, !viewModel.matches.isEmpty {
                        Text("Showing results from your last successful check.")
                            .font(Theme.captionSecondary)
                            .foregroundStyle(.secondary)
                    }
                    Button("Try again") {
                        Task {
                            await viewModel.checkFDA()
                            await viewModel.reload()
                        }
                    }
                    .font(Theme.caption.weight(.semibold))
                }
            } else if let last = viewModel.lastCheckedAt {
                LabeledContent("Last check") {
                    Text(last.formatted(date: .abbreviated, time: .shortened))
                        .foregroundStyle(.secondary)
                }
            }

            if !subscriptions.isPro {
                LabeledContent("Shelf") {
                    Text("\(viewModel.items.count)/\(ShelfLimits.freeTierMaxItems)")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Status")
        }
    }

    private func matchesSection(viewModel: HomeViewModel) -> some View {
        Section {
            ForEach(viewModel.matches) { match in
                NavigationLink(value: HomeRoute.match(match.id)) {
                    MatchRow(match: match)
                        .zoomSource(id: zoomMatchID(match.id), namespace: detailZoom)
                        .accessibilityLabel(A11y.matchLabel(match))
                        .accessibilityHint("Opens match review. Confirm with FDA and the manufacturer.")
                }
            }
        } header: {
            Text("Possible matches — review each one")
        }
    }

    private func allClearSection(lastChecked: Date, itemCount: Int) -> some View {
        Section {
            VStack(alignment: .leading, spacing: Theme.spaceS) {
                Label("No possible matches", systemImage: "checkmark.circle")
                    .font(Theme.rowTitle)
                    .foregroundStyle(.green)
                Text("Nothing in the last FDA check looked related to your \(itemCount) saved item\(itemCount == 1 ? "" : "s").")
                    .font(Theme.bodySecondary)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    private func shelfSection(viewModel: HomeViewModel) -> some View {
        Section {
            ForEach(viewModel.items) { item in
                NavigationLink(value: HomeRoute.supplement(item.id)) {
                    ShelfItemRow(item: item, matchCount: viewModel.matchCount(for: item))
                        .zoomSource(id: zoomSupplementID(item.id), namespace: detailZoom)
                }
                .accessibilityLabel(A11y.shelfItemLabel(item, matchCount: viewModel.matchCount(for: item)))
            }
            .onDelete { offsets in
                Task { await viewModel.delete(at: offsets) }
            }
        } header: {
            Text("Your supplements")
        }
    }

    private func zoomMatchID(_ id: UUID) -> String { "match-\(id.uuidString)" }
    private func zoomSupplementID(_ id: UUID) -> String { "supplement-\(id.uuidString)" }
}

private struct ShelfItemRow: View {
    let item: SupplementItem
    let matchCount: Int

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.displayTitle)
                    .font(Theme.rowTitle)
                if let barcode = item.barcode {
                    Text(barcode)
                        .font(Theme.captionSecondary)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if matchCount > 0 {
                Text("\(matchCount) to review")
                    .font(Theme.captionSecondary.weight(.medium))
                    .foregroundStyle(.orange)
            }
        }
        .frame(minHeight: Theme.minTouchTarget)
        .accessibilityElement(children: .ignore)
    }
}