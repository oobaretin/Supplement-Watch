import SwiftUI
import SupplementWatchCore

enum A11y {
    static func matchLabel(_ match: MatchResult) -> String {
        "\(match.supplement.displayTitle). Possible FDA match. \(match.confidence.rawValue) confidence. Double tap to review."
    }

    static func shelfItemLabel(_ item: SupplementItem, matchCount: Int) -> String {
        if matchCount > 0 {
            return "\(item.displayTitle). \(matchCount) possible matches to review."
        }
        return item.displayTitle
    }
}

struct ScaledFont: ViewModifier {
    @ScaledMetric(relativeTo: .headline) private var headlineSize: CGFloat = 17
    @ScaledMetric(relativeTo: .subheadline) private var subheadSize: CGFloat = 15
    let role: Font.TextStyle

    func body(content: Content) -> some View {
        switch role {
        case .headline:
            content.font(.system(size: headlineSize, weight: .semibold))
        case .subheadline:
            content.font(.system(size: subheadSize))
        default:
            content.font(.body)
        }
    }
}

extension View {
    func scaledFont(_ style: Font.TextStyle) -> some View {
        modifier(ScaledFont(role: style))
    }
}