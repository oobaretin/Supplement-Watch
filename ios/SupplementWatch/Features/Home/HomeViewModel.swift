import Foundation
import Observation
import SwiftData
import SwiftUI
import SupplementWatchCore

enum CheckFocusPhase: Int, CaseIterable {
    case idle
    case checking
    case spotlightResults
    case done
}

@Observable
@MainActor
final class HomeViewModel {
    var items: [SupplementItem] = []
    var pulseShelf = false
    var checkIconPhase = false
    var navigationPath = NavigationPath()
    var checkFocusPhase: CheckFocusPhase = .idle

    private let appModel: AppModel
    private let modelContext: ModelContext

    init(appModel: AppModel, modelContext: ModelContext) {
        self.appModel = appModel
        self.modelContext = modelContext
    }

    var matches: [MatchResult] { appModel.matches }
    var isCheckingFDA: Bool { appModel.isCheckingFDA }
    var lastCheckError: String? { appModel.lastCheckError }
    var lastCheckedAt: Date? { appModel.lastCheckedAt }

    func reload() async {
        items = await appModel.shelfItems()
    }

    func checkFDA() async {
        appModel.lastCheckError = nil
        checkFocusPhase = .checking
        await appModel.refreshFDACheck()
        if appModel.lastCheckError == nil {
            Haptics.success()
            pulseShelf = true
            if matches.isEmpty {
                checkFocusPhase = .done
            } else {
                checkFocusPhase = .spotlightResults
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                checkFocusPhase = .done
            }
        } else {
            Haptics.error()
            checkFocusPhase = .idle
        }
        checkIconPhase.toggle()
        await reload()

        let runID = FDACheckHistoryStore.record(
            context: modelContext,
            errorMessage: appModel.lastCheckError,
            matchCount: matches.count,
            supplementCount: items.count
        )
        if let runID, appModel.lastCheckError == nil {
            try? MatchCacheStore.replaceAll(
                context: modelContext,
                matches: matches,
                checkRunId: runID
            )
        }
    }

    func openAdd(completeOnboarding: Bool = false) {
        navigationPath.append(HomeRoute.add(completeOnboarding: completeOnboarding))
    }

    func popToRoot() {
        navigationPath = NavigationPath()
    }

    func delete(at offsets: IndexSet) async {
        for index in offsets {
            try? await appModel.removeSupplement(id: items[index].id)
        }
        await reload()
        Haptics.light()
    }

    func matchCount(for item: SupplementItem) -> Int {
        matches.filter { $0.supplement.id == item.id }.count
    }
}