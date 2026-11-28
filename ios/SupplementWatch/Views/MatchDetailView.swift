import SwiftUI
import SupplementWatchCore

struct MatchDetailView: View {
    let match: MatchResult
    var zoomNamespace: Namespace.ID?
    var zoomID: String?

    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                headerCard
                VStack(alignment: .leading, spacing: 8) {
                    Text("Why this showed up")
                        .font(Theme.rowTitle)
                    Text(match.reason)
                        .font(Theme.bodySecondary)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("FDA record")
                        .font(Theme.rowTitle)
                    LabeledContent("Product", value: match.record.productDescription ?? "—")
                    LabeledContent("Firm", value: match.record.recallingFirm ?? "—")
                    LabeledContent("Recall #", value: match.record.recallNumber ?? "—")
                    LabeledContent("Classification", value: match.record.classification ?? "—")
                    LabeledContent("Report date", value: match.record.reportDate ?? "—")
                    if let reason = match.record.reasonForRecall {
                        Text("Reason: \(reason)")
                            .font(Theme.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(Theme.screenPadding)
                .background(Theme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))

                Link(destination: FDAWebLinks.recallsSearchURL(recallNumber: match.record.recallNumber)) {
                    Label("View FDA recalls & alerts", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                DisclaimerFooter()
            }
            .padding(Theme.screenPadding)
        }
        .navigationTitle("Review match")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            appModel.markMatchSeen(match.id)
        }
        .accessibilityLabel("Match review for \(match.supplement.displayTitle)")
    }

    @ViewBuilder
    private var headerCard: some View {
        let card = VStack(alignment: .leading, spacing: 8) {
            HStack {
                ConfidenceBadge(confidence: match.confidence)
                Text("Possible match — not confirmed")
                    .font(Theme.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(match.supplement.displayTitle)
                .font(Theme.title)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.screenPadding)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))

        if let zoomNamespace, let zoomID {
            card.matchedGeometryEffect(id: zoomID, in: zoomNamespace)
        } else {
            card
        }
    }
}