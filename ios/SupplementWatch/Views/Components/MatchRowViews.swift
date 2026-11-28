import SwiftUI
import SupplementWatchCore

struct MatchRow: View {
    let match: MatchResult

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.rowSpacing) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(match.supplement.displayTitle)
                        .font(Theme.rowTitle)
                        .scaledFont(.headline)
                    Text(match.record.productDescription ?? "FDA enforcement record")
                        .font(Theme.bodySecondary)
                        .scaledFont(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                ConfidenceBadge(confidence: match.confidence)
            }
            Text("May be related — tap to review and verify.")
                .font(Theme.captionSecondary)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct MatchRowCompact: View {
    let match: MatchResult

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(match.record.productDescription ?? "FDA record")
                    .font(Theme.bodySecondary)
                    .lineLimit(2)
                Text(match.reason)
                    .font(Theme.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            ConfidenceBadge(confidence: match.confidence)
        }
    }
}

struct ConfidenceBadge: View {
    let confidence: MatchConfidence

    var body: some View {
        Text(label)
            .font(Theme.captionSecondary.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .clipShape(Capsule())
            .accessibilityLabel("Confidence: \(label). Review with FDA.")
    }

    private var label: String {
        switch confidence {
        case .high: return "Review"
        case .medium: return "Review"
        case .low: return "Low"
        }
    }

    private var backgroundColor: Color {
        switch confidence {
        case .high: return Theme.brandAlert.opacity(0.35)
        case .medium: return Theme.brandAlert.opacity(0.28)
        case .low: return Color.yellow.opacity(0.35)
        }
    }
}

enum FDAWebLinks {
    static func recallsSearchURL(recallNumber: String?) -> URL {
        if let num = recallNumber?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           !num.isEmpty {
            return URL(string: "https://www.fda.gov/safety/recalls-market-withdrawals-safety-alerts")!
        }
        return URL(string: "https://www.fda.gov/safety/recalls-market-withdrawals-safety-alerts")!
    }
}