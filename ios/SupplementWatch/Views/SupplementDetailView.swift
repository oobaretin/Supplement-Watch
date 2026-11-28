import SwiftUI
import SupplementWatchCore

struct SupplementDetailView: View {
    let supplement: SupplementItem
    var zoomNamespace: Namespace.ID?
    var zoomID: String?

    @EnvironmentObject private var appModel: AppModel

    private var relatedMatches: [MatchResult] {
        appModel.matches.filter { $0.supplement.id == supplement.id }
    }

    var body: some View {
        List {
            Section {
                titleHeader
                LabeledContent("Brand", value: supplement.brand)
                LabeledContent("Product", value: supplement.productName)
                if let barcode = supplement.barcode {
                    LabeledContent("Barcode", value: barcode)
                }
            }
            Section("FDA review") {
                if appModel.isCheckingFDA {
                    HStack {
                        ProgressView()
                        Text("Checking…")
                    }
                } else if relatedMatches.isEmpty {
                    Text("No possible matches from your last check.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(relatedMatches) { match in
                        NavigationLink {
                            MatchDetailView(match: match)
                        } label: {
                            MatchRowCompact(match: match)
                        }
                    }
                }
                Button {
                    Task { await appModel.refreshFDACheck() }
                } label: {
                    Label("Check FDA again", systemImage: "arrow.clockwise")
                }
            }
            Section {
                DisclaimerFooter()
            }
            .listRowBackground(Color.clear)
        }
        .navigationTitle(supplement.brand.isEmpty ? "Supplement" : supplement.brand)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var titleHeader: some View {
        let label = Text(supplement.displayTitle)
            .font(Theme.rowTitle)
            .frame(maxWidth: .infinity, alignment: .leading)

        if let zoomNamespace, let zoomID {
            label.matchedGeometryEffect(id: zoomID, in: zoomNamespace)
        } else {
            label
        }
    }
}