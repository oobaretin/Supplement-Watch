import StoreKit
import SwiftUI

struct SubscriptionDisclosureView: View {
    let products: [Product]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(
                "Payment is charged to your Apple ID. Subscriptions automatically renew unless canceled at least 24 hours before the end of the current period. Manage or cancel in Settings → Apple ID → Subscriptions."
            )
            .font(Theme.captionSecondary)
            .foregroundStyle(.secondary)

            if let periodLabel = primaryRenewalLabel {
                Text("Selected plan renews every \(periodLabel).")
                    .font(Theme.captionSecondary)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 16) {
                Link("Privacy Policy", destination: AppLegalConfig.privacyPolicyURL)
                Link("Terms of Use (EULA)", destination: AppLegalConfig.termsOfUseURL)
            }
            .font(Theme.captionSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var primaryRenewalLabel: String? {
        guard let product = products.first, let period = product.subscription?.subscriptionPeriod else {
            return nil
        }
        return period.localizedLabel
    }
}

private extension Product.SubscriptionPeriod {
    var localizedLabel: String {
        switch (unit, value) {
        case (.month, 1): return "month"
        case (.year, 1): return "year"
        case (.week, 1): return "week"
        default: return "\(value) \(String(describing: unit))"
        }
    }
}