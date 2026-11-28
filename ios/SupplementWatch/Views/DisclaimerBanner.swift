import SwiftUI
import SupplementWatchCore

struct DisclaimerBanner: View {
    var body: some View {
        Label {
            Text(MatchResult.confirmWithFDADisclaimer)
                .font(Theme.caption)
                .foregroundStyle(.secondary)
        } icon: {
            Image(systemName: "exclamationmark.shield")
                .foregroundStyle(.orange)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))
        .accessibilityElement(children: .combine)
    }
}

/// Lightweight compliance line for footers and detail screens.
struct DisclaimerFooter: View {
    var body: some View {
        Text("Confirm details on FDA.gov and with the manufacturer before changing what you take.")
            .font(Theme.captionSecondary)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
    }
}