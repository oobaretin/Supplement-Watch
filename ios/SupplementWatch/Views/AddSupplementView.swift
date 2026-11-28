import SwiftUI
import SupplementWatchCore

struct AddSupplementView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var subscriptions: SubscriptionService

    var completeOnboardingOnSave: Bool = false

    @State private var brand = ""
    @State private var productName = ""
    @State private var barcode: String?
    @State private var showScanner = false
    @State private var errorMessage: String?
    @State private var showPaywall = false
    @State private var isLookingUpBarcode = false
    @State private var barcodeLookupFailed = false
    @State private var isSaving = false
    @State private var currentShelfCount = 0
    @State private var savePulse = false

    var body: some View {
        Form {
            Section {
                TextField("Brand", text: $brand)
                TextField("Product name", text: $productName)
            } header: {
                Text("Product")
            } footer: {
                Text("Use the name on the label — matching works best with the brand and product text.")
            }

            Section {
                Button {
                    showScanner = true
                } label: {
                    Label("Scan barcode (optional)", systemImage: "barcode.viewfinder")
                }
                if let barcode {
                    Text("Scanned: \(barcode)")
                        .font(Theme.caption)
                        .foregroundStyle(.secondary)
                }
                if isLookingUpBarcode {
                    HStack {
                        ProgressView()
                        Text("Looking up product…")
                            .font(Theme.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if barcodeLookupFailed {
                    Text("Couldn't find this barcode. Enter brand and product manually.")
                        .font(Theme.caption)
                        .foregroundStyle(.orange)
                }
            } footer: {
                Text("Barcode lookup uses Open Food Facts when available. Many supplements aren't listed there.")
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .font(Theme.caption)
                }
            }

            if !subscriptions.isPro {
                Section {
                    Text("\(remainingSlots) slot\(remainingSlots == 1 ? "" : "s") left on the free shelf (\(ShelfLimits.freeTierMaxItems) max, \(currentShelfCount) used).")
                        .font(Theme.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Add supplement")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(!canSave || isSaving)
            }
        }
        .sheet(isPresented: $showScanner) {
            BarcodeScannerView { code in
                barcode = code
                showScanner = false
                Task { await prefillFromBarcode(code) }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
        }
        .task {
            currentShelfCount = await appModel.shelfItems().count
        }
        .successPulse(trigger: $savePulse)
    }

    private var remainingSlots: Int {
        max(0, ShelfLimits.freeTierMaxItems - currentShelfCount)
    }

    private var canSave: Bool {
        !brand.trimmingCharacters(in: .whitespaces).isEmpty
            || !productName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func prefillFromBarcode(_ code: String) async {
        isLookingUpBarcode = true
        barcodeLookupFailed = false
        defer { isLookingUpBarcode = false }
        guard let product = await appModel.lookupBarcode(code) else {
            barcodeLookupFailed = true
            return
        }
        if brand.isEmpty { brand = product.brand }
        if productName.isEmpty { productName = product.productName }
    }

    private func save() {
        Task {
            isSaving = true
            defer { isSaving = false }
            do {
                try await appModel.addSupplement(
                    brand: brand,
                    productName: productName,
                    barcode: barcode,
                    runFDACheck: true
                )
                if completeOnboardingOnSave {
                    appModel.completeOnboarding()
                }
                savePulse = true
                try? await Task.sleep(nanoseconds: 200_000_000)
                dismiss()
            } catch let error as ShelfError {
                if case .freeTierCapReached = error {
                    showPaywall = true
                }
                errorMessage = error.localizedDescription
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}