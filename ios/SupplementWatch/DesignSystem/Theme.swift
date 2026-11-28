import SwiftUI

enum Theme {
    // Spacing scale (8pt grid)
    static let spaceXS: CGFloat = 4
    static let spaceS: CGFloat = 8
    static let spaceM: CGFloat = 12
    static let spaceL: CGFloat = 16
    static let spaceXL: CGFloat = 20
    static let space2XL: CGFloat = 24
    static let screenPadding: CGFloat = spaceXL
    static let sectionSpacing: CGFloat = spaceL
    static let rowSpacing: CGFloat = spaceS
    static let cardCornerRadius: CGFloat = 14
    static let minTouchTarget: CGFloat = 44

    static let title = Font.title2.weight(.bold)
    static let screenTitle = Font.largeTitle.weight(.bold)
    static let rowTitle = Font.headline
    static let bodySecondary = Font.subheadline
    static let caption = Font.caption
    static let captionSecondary = Font.caption2

    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let dimmedSecondary = Color.primary.opacity(0.55)
    static let subtleFill = Color.accentColor.opacity(0.12)

    static let brandTeal = Color(red: 0.18, green: 0.62, blue: 0.62)
    static let brandLeaf = Color(red: 0.62, green: 0.81, blue: 0.38)
    static let brandAlert = Color(red: 1.0, green: 0.58, blue: 0.0)
}