import Foundation

enum HomeRoute: Hashable {
    case add(completeOnboarding: Bool = false)
    case supplement(UUID)
    case match(UUID)
}