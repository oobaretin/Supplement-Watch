import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptions: SubscriptionService

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                    Text("Supplement Watch Pro")
                        .font(Theme.screenTitle)
                    Text("More shelf space and automatic monitoring — so you don't have to remember to check.")
                        .font(Theme.bodySecondary)
                        .foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 10) {
                        benefit("Unlimited supplements on your shelf")
                        benefit("Automatic FDA checks about every 24 hours")
                        benefit("Push when something may need your review")
                    }
                    .padding(.vertical, 4)

                    if subscriptions.products.isEmpty {
                        ProgressView("Loading plans…")
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else {
                        ForEach(sortedProducts, id: \.id) { product in
                            Button {
                                Task { await subscriptions.purchase(product) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(product.displayName)
                                            .font(Theme.rowTitle)
                                        if product.id.contains("yearly") {
                                            Text("Best value")
                                                .font(Theme.captionSecondary.weight(.semibold))
                                                .foregroundStyle(.green)
                                        }
                                    }
                                    Spacer()
                                    Text(product.displayPrice)
                                        .font(Theme.rowTitle)
                                }
                                .padding(Theme.screenPadding)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.subtleFill)
                                .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))
                            }
                            .buttonStyle(.plain)
                            .disabled(subscriptions.purchaseInFlight)
                        }
                    }

                    Button("Restore purchases") {
                        Task { await subscriptions.restore() }
                    }
                    .font(Theme.caption)

                    Button("Continue with free plan") {
                        dismiss()
                    }
                    .font(Theme.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)

                    SubscriptionDisclosureView(products: subscriptions.products)

                    DisclaimerFooter()

                    if let error = subscriptions.lastError {
                        Text(error).font(Theme.caption).foregroundStyle(.red)
                    }
                }
                .padding(Theme.screenPadding)
            }
            .navigationTitle("Upgrade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onChange(of: subscriptions.isPro) { _, isPro in
                if isPro { dismiss() }
            }
        }
    }

    private var sortedProducts: [Product] {
        subscriptions.products.sorted { lhs, rhs in
            if lhs.id.contains("yearly") { return true }
            if rhs.id.contains("yearly") { return false }
            return lhs.price < rhs.price
        }
    }

    private func benefit(_ text: String) -> some View {
        Label(text, systemImage: "checkmark.circle.fill")
            .font(Theme.bodySecondary)
            .foregroundStyle(.primary)
    }
}